import json
import os
import plistlib
from pathlib import Path


def signing_settings(profile_path, bundle_id):
    with profile_path.open("rb") as profile_file:
        profile = plistlib.load(profile_file)

    team_id = profile["TeamIdentifier"][0]
    entitlements = profile["Entitlements"]
    if not profile.get("ProvisionedDevices") or entitlements.get("get-task-allow"):
        raise SystemExit(f"{profile_path.stem} requires an Ad Hoc distribution profile.")
    app_id = entitlements["application-identifier"]
    if app_id.split(".", 1)[1] != bundle_id:
        raise SystemExit(f"{profile_path.stem} profile must match {bundle_id}.")

    return {
        "CODE_SIGN_STYLE": "Manual",
        "CODE_SIGN_IDENTITY": "Apple Distribution",
        "DEVELOPMENT_TEAM": team_id,
        "PROVISIONING_PROFILE_SPECIFIER": profile["UUID"],
    }


def main():
    temp = Path(os.environ["RUNNER_TEMP"])
    base_id = os.environ["IOS_BUNDLE_ID"]
    signed = os.environ["SIGNED"] == "true"
    spec = json.loads(Path("project.yml").read_text(encoding="utf-8"))

    for target, profile, bundle_id in (
        ("WidgetDreco", "App", base_id),
        ("DrecoWidgets", "Widget", f"{base_id}.widgets"),
    ):
        settings = spec["targets"][target]["settings"]["base"]
        settings["PRODUCT_BUNDLE_IDENTIFIER"] = bundle_id
        if signed:
            settings.update(signing_settings(temp / f"{profile}.plist", bundle_id))
        else:
            settings["CODE_SIGNING_ALLOWED"] = "NO"

    Path(".ci-project.yml").write_text(json.dumps(spec), encoding="utf-8")


if __name__ == "__main__":
    main()
