"""A fake Groq. The model name in the request picks the reply."""
import json, sys
from http.server import BaseHTTPRequestHandler, HTTPServer

class Handler(BaseHTTPRequestHandler):
    def do_POST(self):
        body = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
        model, text = body["model"], body["messages"][1]["content"]
        status = int(model) if model.isdigit() else 200
        reply = {"fix": text.replace("has went", "have gone"), "long": "Sure! " * 100, "cut": text}.get(model, "")
        if "gpt-oss" in model: reply = body.get("reasoning_effort", "missing")
        finish = "length" if model == "cut" else "stop"
        data = json.dumps({"choices": [{"message": {"content": reply}, "finish_reason": finish}]}).encode()
        self.send_response(status)
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)
    def log_message(self, *args): pass

server = HTTPServer(("127.0.0.1", 0), Handler)
open(sys.argv[1], "w").write(str(server.server_port))
server.serve_forever()
