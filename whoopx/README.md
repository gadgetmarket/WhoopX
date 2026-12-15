# WhoopX

A native iPhone and iPad app written in SwiftUI, made with Borel.

## Open it in Xcode

You need a Mac with Xcode 15 or later.

1. Install XcodeGen, which turns `project.yml` into an Xcode project: `brew install xcodegen`.
2. In this folder, run `xcodegen`. It writes `App.xcodeproj`.
3. Open `App.xcodeproj` in Xcode.
4. Select the App target, open Signing & Capabilities, and pick your team.
5. Choose a simulator or your iPhone, and press Run.

## What is in this folder

- `Sources/`: the app's Swift code.
- `Sources/BorelKit/`: Borel's code for the app's accounts, data, storage and AI. It talks to Borel's servers, so
  those keep working while this app is still on Borel.
- `Resources/`: the app icon and the privacy manifest Apple asks for.
- `project.yml`: the project settings XcodeGen reads. Change the bundle identifier there before you publish the
  app under your own Apple account.
