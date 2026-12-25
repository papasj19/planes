# Working in papasj19/planes

Start at the repository root. Read only the documentation relevant to the requested app. Keep the two apps independent.

| Request | Working directory | Start here |
| --- | --- | --- |
| FlightSight, SkyBubble, Mac app or desktop widget | `mac-app/v2/SkyBubble/` | [Mac overview](mac-app/README.md) and [v2 folder guide](mac-app/v2/SkyBubble/Documentation/FOLDER_GUIDE.md) |
| Original SkyBubble or v1 | `mac-app/SkyBubble/` | [Original context](mac-app/NEXT_AGENT_CONTEXT.md) |
| Wingbook, aviation app, mobile or Expo | `aviation-app/` | [Wingbook setup](aviation-app/README.md) |

Use v2 for new Mac work unless the user specifies v1. Both copies use the same project and scheme names. Check the full path before editing or running Xcode tests. Keep v1 intact unless explicitly targeted.

Run Expo and npm commands from `aviation-app/`. Keep its lockfile there. Treat earlier prompts and audits as historical context. Verify current behavior against the code.

This repository is public. Keep credentials, private receiver locations and local configuration out of Git.
