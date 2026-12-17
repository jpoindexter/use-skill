#!/usr/bin/env python3
"""List enabled Codex skills for a workspace as JSON Lines."""

import argparse
import json
from pathlib import Path
import subprocess
import sys
from threading import Timer


def send(server, message):
    print(json.dumps(message), file=server.stdin, flush=True)


def receive(server, request_id):
    for line in server.stdout:
        message = json.loads(line)
        if message.get("id") != request_id:
            continue
        if "error" in message:
            raise RuntimeError(message["error"]["message"])
        return message["result"]
    raise RuntimeError("Codex exited or timed out before returning the skill inventory")


def list_skills(cwd):
    with subprocess.Popen(
        ["codex", "app-server", "--listen", "stdio://"],
        cwd=cwd,
        stdin=subprocess.PIPE,
        stdout=subprocess.PIPE,
        stderr=subprocess.DEVNULL,
        text=True,
        encoding="utf-8",
    ) as server:
        deadline = Timer(20, server.kill)
        deadline.start()
        try:
            send(server, {
                "id": 1,
                "method": "initialize",
                "params": {"clientInfo": {"name": "use-skill", "version": "1.0.0"}},
            })
            receive(server, 1)
            send(server, {"method": "initialized"})
            send(server, {
                "id": 2,
                "method": "skills/list",
                "params": {"cwds": [str(cwd)], "forceReload": True},
            })
            return receive(server, 2)["data"]
        finally:
            deadline.cancel()
            server.kill()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--cwd", type=Path, default=Path.cwd(), help="workspace to inspect")
    cwd = parser.parse_args().cwd.resolve()
    try:
        entries = list_skills(cwd)
        entry = next((item for item in entries if Path(item["cwd"]).resolve() == cwd), None)
        if entry is None:
            raise RuntimeError("Codex returned no inventory for the requested workspace")
        skills = {}
        for skill in entry["skills"]:
            if skill["enabled"]:
                identity = skill["name"], skill.get("pluginId"), Path(skill["path"]).resolve()
                skills.setdefault(identity, skill)
    except (OSError, RuntimeError, ValueError, KeyError) as error:
        parser.exit(1, f"Could not list Codex skills for {cwd}: {error}\n")

    for skill in skills.values():
        print(json.dumps(skill, ensure_ascii=False))
    print(f"{len(skills)} enabled skills for {cwd}.", file=sys.stderr)
    if entry.get("errors"):
        print(f"Codex reported {len(entry['errors'])} skill discovery errors.", file=sys.stderr)


if __name__ == "__main__":
    main()
