# iOS share intake

Users share a PDF or image from the iOS share sheet and tap **Concluir** after
DeduzAí confirms it received the attachment. They then open DeduzAí to continue
the import. The Share Extension stages the file in the App Group. The app
consumes it on launch or when it next becomes active.

## Signing and provisioning

- Open `ios/Runner.xcworkspace` and select the signing team for **Runner** and
  **ShareExtension**.
- Register `br.com.skillo.deduzai` and `br.com.skillo.deduzai.ShareExtension` as
  explicit App IDs. Enable App Groups for both IDs and assign the registered
  group `group.br.com.skillo.deduzai` to both.
- Select provisioning profiles that include the group on both targets in each
  signed configuration. Debug, Profile and Release use the same App IDs and
  group. The Dart entrypoints share these native targets. If a deployment
  changes the Runner bundle ID, update the extension bundle ID to the new
  Runner ID followed by `.ShareExtension`.
- The **Runner** scheme builds and embeds `ShareExtension.appex`. Test signed
  handoff on an iPhone before distributing the app. A simulator or an unsigned
  build can verify compilation without exercising device provisioning.
