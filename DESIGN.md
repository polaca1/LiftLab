# Design research · Light the coast

I reviewed Apple’s published descriptions and screenshots of Distinguished Winners from 2024–2026. Those profiles show how the apps work and what their authors valued. They are case studies rather than a complete record of judging.

| Reference | What the app did | What LiftLab applies |
| --- | --- | --- |
| Yume’s Spellbook, 2025 | Taught an abstract topic through a wizard’s specific task and a coherent visual world. | Players see a dark lighthouse and a lens with a destination. The need to lift the lens gives the mechanism a purpose from the first shot. |
| Steady Hands, 2026 | Kept the interface calm, then placed drawings in a personal 3D museum so the experience ended in something the user made. | A quiet opening, a consistent accent for each rope and a final return to the coast. Lighting the lantern is the payoff for the two lifts. |
| Pitch Coach, 2026 | Gave feedback while users spoke, when they could connect it to what they had just done. | On every pull, wheel rotation and lens travel show cause and effect. Short rope pulses support what is already visible. |
| LeViola, 2026 | Used native hand tracking to expose an existing physical action in an accessible form. | A downward drag mirrors pulling a real rope. In the moving setup the wheel visibly travels with the lens and the two supporting strands remain in view. |
| Asuo, 2026 | Built VoiceOver and optional audio into the interaction itself. | The same lift is available by drag, a visible button or a VoiceOver adjustment. Mechanical changes are visible with sound and haptics disabled. |
| ColortheGoalDaruma, 2026 | Built the experience around a few meaningful gestures, grounded in an existing ritual. | A small number of actions carries the story. The captions describe what the user is seeing or can do next. |
| CryptOh, 2024 | Focused on one practical takeaway. | The final panel compares the same lift side by side and leaves one principle: a pulley trades force for rope. |

Sources: [Distinguished Winners gallery](https://developer.apple.com/swift-student-challenge/distinguished-winners/) and [Apple’s 2026 winner profiles](https://www.apple.com/newsroom/2026/05/ai-meets-accessibility-in-this-years-swift-student-challenge/).

The model assumes a 10 kg lens, a 1 m rise and ideal pulleys. A fixed pulley needs approximately 98 N and 1 m of rope. A moving pulley with two supporting strands needs approximately 49 N and 2 m of rope. Both take about 98 J. Haptic intensity represents the change in tension as an artistic cue.

The coastal background was generated with OpenAI’s image tool. The rig, water overlays and lantern beam are drawn in SwiftUI. The app uses locally synthesized sound. Codex assisted with research, design iteration, implementation and GitHub Actions. Apple’s [2027 policy](https://developer.apple.com/swift-student-challenge/policy/) requires disclosure of AI use and significant individual contribution and technical understanding. The beta and its IPA are development artifacts. A submission uses the Xcode project in a ZIP, with the entrant’s own work and written responses.
