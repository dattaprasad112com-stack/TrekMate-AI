# TrekMate AI – updated project

This ZIP contains the updated Flutter project source.

## Changes included
- Removed the Nature Scanner screen and its bottom-navigation entry.
- Updated Firebase startup to use the existing `lib/firebase_options.dart` configuration for Web, Android, iOS, macOS and Windows.
- Improved the built-in Trek Assistant with richer trekking, packing, weather and safety answers, plus simple follow-up context.
- Added an editable **From** field to the map route panel. Search a starting place and press Enter or the search icon to calculate a road route to the trek/location selected from Home.
- Displays the OSRM road-distance and driving-time estimate when a route is found. This is separate from the trek's trail distance.
- Start Trek is disabled until a route is available.
- Added browser handling for journal photo/video selection using browser data URLs. Browser journal media is kept as data URLs in local preferences; browser storage limits apply, especially for large videos.

## Run it
1. Extract this ZIP.
2. Open the `Trekmate_ai` folder in Android Studio or VS Code.
3. Run `flutter pub get`.
4. Run `flutter run -d chrome` for the web app, or choose your Android/iOS/Windows/macOS device.
5. For a web release build, run `flutter build web`.

## Important notes
- The route line and ETA use the public OSRM routing service and OpenStreetMap place search. Internet access is required. OSRM's route is a **driving route to the selected destination**, not a verified hiking-trail GPX. Verify trailhead access and trail conditions locally before trekking.
- The existing trek distances are trail-listing values; they are not the road distance from your starting point.
- The assistant is an improved in-app knowledge-based helper, not a connected generative AI model. No AI provider API key was included in the supplied project.
- The trek catalog remains the three supplied treks. I did not add unverified fort coordinates or pretend a road route is a hiking trail; additional forts should be added with verified trailhead/approach data.
- The supplied project did not contain a Community screen or Firestore/Storage community implementation, so none has been invented or replaced.
- Firebase options were already supplied in the project and are now used during initialization. Confirm that the Firebase project has the required Authentication providers and authorized web domains enabled.
- Flutter and Dart SDKs were not available in the packaging environment. The project was edited but could not be run through `flutter analyze`, `flutter test` or platform builds here. Run `flutter pub get` and test on your target devices before submission.
