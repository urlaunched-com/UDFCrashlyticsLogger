# UDFCrashlyticsLogger

**A custom logger for SwiftUI-UDF applications with Firebase Crashlytics integration.**

UDFCrashlyticsLogger is a custom logger built for SwiftUI-UDF that sends logs and error reports directly to Firebase Crashlytics. This integration provides real-time logging for actions and error reporting, allowing for more effective debugging and issue tracking in production applications.

## Features

- **Firebase Crashlytics integration**: Automatically logs actions and errors to Firebase Crashlytics.
- **Action filtering**: Ignore unnecessary actions like `UpdateFormField` to reduce log noise.
- **Names only**: By default the name of an action is sent, never its values.
- **Error handling**: Records errors as non-fatal errors with their codes.
- **Memory warnings**: Special handling for memory warning actions (`Actions.ApplicationDidReceiveMemoryWarning`).
  
---

## Installation

### Setup Firebase following official Firebase Crashlytics guide.
  - Add library via package manager.
  - Init via reducer.

``` swift
        import UDF
        struct AppState: AppReducer {
            // MARK: - Frameworks reducers
            var firebase = FirebaseReducer()
        }
        
        import UDF
        import FirebaseCore

        struct FirebaseReducer: Reducible {
            mutating func reduce(_ action: some Action) {
                switch action {
                case is Actions.ApplicationDidLaunchWithOptions:
                    configureFirebase()
                default:
                    break
                }
            }
        }

        // MARK: - configureFirebase
        private extension FirebaseReducer {
            func configureFirebase() {
                let filePath = Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist")!
                let options = FirebaseOptions(contentsOfFile: filePath)
                FirebaseApp.configure(options: options!)
            }
        }
```
  - Add New Run Script Phase as described in Firebase Crashlytics [guide](https://firebase.google.com/docs/crashlytics/get-started?platform=ios).
    

### Add **UDFCrashlyticsLogger** to your project via Swift Package Manager:

```swift
dependencies: [
    .package(url: "https://github.com/youarelaunched/UDFCrashlyticsLogger.git", from: "1.0.0")
]
```

## Usage

Add the logger to the store:

```swift
let store = EnvironmentStore(initial: AppState(), loggers: [.crashlytics])
```

### What is sent by default

- **Actions**: only the name of the type, for example `DidLoadItem<User>`. The values of an action are not sent.
- **Errors** (`Actions.Error`): the text `Actions.Error code 401`. The error is also recorded as a non-fatal error with this text, its code and the type of its `id`. The message, the `id` and the `meta` are not sent.
- **Memory warnings**: the name of the action, and a non-fatal error with the code 101.
- **Not sent**: silent actions, also when the silent action is an error, and form field updates (`UpdateFormField`).

### Own descriptor and filters

Pass an own `ActionDescriptor` to send more. Its text is also the description of the recorded error, so add only values that are safe to send.

```swift
struct AppActionDescriptor: ActionDescriptor {
    func description(for action: LoggingAction) -> String {
        switch action.value {
        case let loadPage as Actions.LoadPage:
            "LoadPage \(loadPage.pageNumber)"
        default:
            TypeNameActionDescriptor().description(for: action)
        }
    }
}

let store = EnvironmentStore(
    initial: AppState(),
    loggers: [
        CrashlyticsLogger(
            actionFilters: [.default, UpdateFormFieldActionFilter()],
            actionDescriptor: AppActionDescriptor()
        )
    ]
)
```

Own filters replace the default ones, so keep `.default` and `UpdateFormFieldActionFilter()` in the list if you need them.

`StringDescribingActionDescriptor` of UDF sends an action with all its values. Do not use it when actions hold tokens or personal data.

## License

This project is licensed under the MIT License. See the [LICENSE](LICENSE) file for more information.

## Contributing

Contributions are welcome! If you have any bug reports, feature requests, or suggestions, please open an issue or submit a pull request.

## Contact

For questions or support, feel free to contact us at [youarelaunched.com](https://youarelaunched.com).​
