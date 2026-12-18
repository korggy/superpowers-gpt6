"""Minimal stdio client shared by the disposable Codex evaluation fixtures."""
import json
import os
import subprocess
from threading import Timer

MODEL = "gpt-6.3-astra"
EFFORT = "medium"


def check_model(result):
    if result.get("model") != MODEL:
        raise ValueError("Wrong or missing resolved model")
    if result.get("reasoningEffort") != EFFORT:
        raise ValueError("Wrong or missing resolved reasoning effort")


def check_notification(msg):
    if msg.get("method") == "model/rerouted":
        raise ValueError("Model rerouted during evaluation")


class AppServer:
    def __init__(self, cli, profile, workspace, records, *, decisions=False, timeout=600):
        features = ["remote_plugin", "apps", "hooks"]
        if decisions:
            features.append("plugins")
        self.argv = [str(cli), *[arg for feature in features for arg in ("--disable", feature)],
                     "app-server", "--stdio"]
        self.profile, self.workspace = profile, workspace
        self.records, self.timeout = records, timeout
        self.serial = 0

    def __enter__(self):
        self.proc = subprocess.Popen(
            self.argv, env={**os.environ, "CODEX_HOME": str(self.profile)}, cwd=self.workspace,
            stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
            text=True, encoding="utf-8",
        )
        self.timer = Timer(self.timeout, self.proc.kill)
        self.timer.start()
        return self

    def __exit__(self, *exc):
        self.timer.cancel()
        if self.proc.poll() is None:
            self.proc.terminate()
        self.proc.wait(timeout=10)
        self.proc.stdin.close()
        self.proc.stdout.close()

    def initialize(self):
        self.rpc("initialize", {"clientInfo": {"name": "bettergood-eval", "version": "2"},
                                "capabilities": {"experimentalApi": True}})
        self.send({"method": "initialized"})

    def send(self, message):
        self.proc.stdin.write(json.dumps(message) + "\n")
        self.proc.stdin.flush()

    def receive(self):
        line = self.proc.stdout.readline()
        if not line:
            if not self.timer.is_alive():
                raise TimeoutError("Codex sample exceeded the time limit")
            raise RuntimeError("Codex app-server closed its output")
        msg = json.loads(line)
        method = msg.get("method")
        if method and "id" in msg:
            raise RuntimeError("Unexpected client request: " + method)
        if method in ("item/completed", "turn/completed", "thread/compacted", "model/rerouted"):
            self.records.append(msg)
        check_notification(msg)
        return msg

    def rpc(self, method, params):
        self.serial += 1
        self.send({"id": self.serial, "method": method, "params": params})
        while True:
            msg = self.receive()
            if msg.get("id") == self.serial:
                if "error" in msg:
                    raise RuntimeError(f"{method} failed (RPC code {msg['error'].get('code')})")
                return msg["result"]

    def start(self, *, ephemeral=False, resume=None):
        params = {"cwd": str(self.workspace), "model": MODEL, "approvalPolicy": "never",
                  "sandbox": "read-only" if ephemeral else "workspace-write",
                  "config": {"model_reasoning_effort": EFFORT}}
        if resume is None:
            params.update(ephemeral=ephemeral, allowProviderModelFallback=False)
            start = self.rpc("thread/start", params)
        else:
            params.update(threadId=resume, excludeTurns=True)
            start = self.rpc("thread/resume", params)
        self.records.append({"requested": params, "model": start.get("model"),
                             "reasoningEffort": start.get("reasoningEffort"),
                             "thread": start["thread"]["id"],
                             "instructionSources": start.get("instructionSources"),
                             "sandbox": start.get("sandbox"), "approvalPolicy": start.get("approvalPolicy")})
        check_model(start)
        if resume is not None and start["thread"]["id"] != resume:
            raise ValueError("Resumed a different thread")
        if start.get("approvalPolicy") != "never":
            raise ValueError("Unexpected approval policy")
        if ephemeral and (start.get("instructionSources") or start.get("sandbox", {}).get("type") != "readOnly"):
            raise ValueError("Expected a read-only decision thread without instruction files")
        return start["thread"]["id"]

    def turn(self, thread, inputs):
        result = self.rpc("turn/start", {"threadId": thread, "input": inputs, "effort": EFFORT})
        return self._completed(thread, result["turn"]["id"])

    def compact(self, thread):
        self.rpc("thread/compact/start", {"threadId": thread})
        return self._completed(thread, None)

    def _completed(self, thread, turn_id):
        # Manual compaction returns an empty acknowledgement. Bind its completed
        # turn to the compaction item, never to an arbitrary next completion.
        while True:
            msg = self.receive()
            params = msg.get("params", {})
            if (turn_id is None and params.get("threadId") == thread and
                    (msg.get("method") == "thread/compacted" or
                     (msg.get("method") == "item/completed" and
                      params["item"]["type"] == "contextCompaction"))):
                turn_id = params["turnId"]
            if msg.get("method") == "turn/completed":
                if params["threadId"] != thread or params["turn"]["id"] != turn_id:
                    raise ValueError("Unexpected completed turn")
                if params["turn"]["status"] != "completed":
                    raise RuntimeError("Turn did not complete successfully")
                return turn_id
