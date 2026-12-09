"""Validate the actual aapt XML tree including activity aliases and provider authorities."""
import re

def parse_tree(source):
    root = {"tag": "root", "attrs": {}, "children": []}
    stack = [(-1, root)]
    for line in source.splitlines():
        elem = re.match(r"^(\s*)E: ([\w:-]+)(?:\s|$)", line)
        if elem:
            indent = len(elem[1])
            while stack[-1][0] >= indent:
                stack.pop()
            node = {"tag": elem[2], "attrs": {}, "children": []}
            stack[-1][1]["children"].append(node)
            stack.append((indent, node))
            continue
        attr = re.match(r"^\s*A: ([\w:-]+)(?:\(0x[0-9a-fA-F]+\))?=(.*)$", line)
        if attr and len(stack)>1:
            raw = attr[2]
            quoted = re.match(r'^"([^"]*)"', raw)
            stack[-1][1]["attrs"][attr[1]] = quoted[1] if quoted else raw.strip()
    return root

def children(node, tag):
    return [x for x in node["children"] if x["tag"] == tag]

def is_true(value):
    return value in ("true", "(type 0x12)0xffffffff", "(type 0x12)0x1")

def enabled(node):
    return node["attrs"].get("android:enabled", "true") not in ("false", "(type 0x12)0x0")

def verify_manifest(source):
    manifests = children(parse_tree(source), "manifest")
    assert len(manifests)==1, "missing manifest"
    apps = children(manifests[0], "application")
    assert len(apps)==1 and enabled(apps[0]), "missing or disabled application"
    app = apps[0]
    activities = {x["attrs"].get("android:name"): x for x in children(app, "activity")}
    launchers = []
    for node in children(app, "activity") + children(app, "activity-alias"):
        attr = node["attrs"]
        if not enabled(node) or not is_true(attr.get("android:exported")):
            continue
        if node["tag"] == "activity-alias":
            target = activities.get(attr.get("android:targetActivity"))
            if not target or not enabled(target):
                continue
        for intent in children(node, "intent-filter"):
            actions = {x["attrs"].get("android:name") for x in children(intent, "action")}
            categories = {x["attrs"].get("android:name") for x in children(intent, "category")}
            if "android.intent.action.MAIN" in actions and "android.intent.category.LAUNCHER" in categories:
                assert attr.get("android:name"), "unnamed launcher"
                launchers.append(attr["android:name"])
                break
    assert launchers, "no enabled exported MAIN/LAUNCHER activity or alias"
    providers = {}
    for node in children(app, "provider"):
        attr = node["attrs"]
        name = attr.get("android:name")
        authorities = attr.get("android:authorities", "").split(";")
        for authority in authorities:
            assert name and authority and "${" not in authority, "invalid provider authority"
            assert authority not in providers, f"duplicate provider authority {authority}: {providers.get(authority)} / {name}"
            providers[authority] = name
    return launchers, providers
