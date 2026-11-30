#!/bin/bash
# Prints the id of the simulator that the unit tests run on: an iPhone of the newest iOS runtime,
# among the simulators that are installed and that the selected Xcode lists as available. An
# iPhone is a simulator whose device type belongs to the product family iPhone; the name of a
# simulator is never matched against a list. A simulator that carries the stock name of its device
# type is preferred to one that somebody renamed, and then the first by name wins, so the choice
# is the same on every run.
#
# The script creates no simulator and downloads no runtime. With no such simulator it says so on
# standard error and exits with an error.
#
# Spec: docs/specs/E-01-project-skeleton.md, "Commands".
set -u

# jq is part of macOS (since macOS 15), so the script needs nothing from outside the system.
[ -x /usr/bin/jq ] || {
  echo "pick-simulator.sh: /usr/bin/jq is not there" >&2
  exit 2
}

devices="$(xcrun simctl list devices available --json)" || {
  echo "pick-simulator.sh: xcrun simctl list devices failed" >&2
  exit 2
}
device_types="$(xcrun simctl list devicetypes --json)" || {
  echo "pick-simulator.sh: xcrun simctl list devicetypes failed" >&2
  exit 2
}
runtimes="$(xcrun simctl list runtimes --json)" || {
  echo "pick-simulator.sh: xcrun simctl list runtimes failed" >&2
  exit 2
}

# The runtimes are tried from the newest. The first one that has an iPhone gives the answer.
id="$(
  /usr/bin/jq -r -n \
    --argjson devices "$devices" \
    --argjson deviceTypes "$device_types" \
    --argjson runtimes "$runtimes" '
      ($deviceTypes.devicetypes
        | map(select(.productFamily == "iPhone") | {key: .identifier, value: .name})
        | from_entries) as $phones
      | [ $runtimes.runtimes[]
          | select(.platform == "iOS" and .isAvailable)
          | . as $runtime
          | {
              version: (.version | split(".") | map(tonumber? // 0)),
              phones: [
                ($devices.devices[$runtime.identifier] // [])[]
                | select(.isAvailable and ($phones[.deviceTypeIdentifier] != null))
                | {
                    udid,
                    name,
                    renamed: (.name != $phones[.deviceTypeIdentifier])
                  }
              ]
            }
          | select(.phones | length > 0)
        ]
      | sort_by(.version) | reverse | first // empty
      | .phones | sort_by([.renamed, .name]) | first | .udid
    '
)" || {
  echo "pick-simulator.sh: reading the list of simulators failed" >&2
  exit 2
}

if [ -z "$id" ]; then
  echo "pick-simulator.sh: no iPhone simulator of an iOS runtime is installed for this Xcode" >&2
  echo "pick-simulator.sh: installing a runtime is a step for kyukhin; nothing is created here" >&2
  exit 1
fi

echo "$id"
