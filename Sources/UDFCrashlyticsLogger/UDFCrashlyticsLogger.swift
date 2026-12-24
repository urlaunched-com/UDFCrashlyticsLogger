import UDF
import FirebaseCrashlytics

/// `CrashlyticsLogger` is a custom logger that conforms to `ActionLogger` and integrates with Firebase Crashlytics.
/// It logs actions to Firebase Crashlytics, with special handling for errors and memory warnings.
///
/// This logger:
/// - Filters out irrelevant actions, such as `UpdateFormField` and silent actions.
/// - Sends only the name of an action by default, never its values.
/// - Logs every action to Crashlytics as a simple log entry, so the action log also includes errors and memory warnings.
/// - Records errors to Crashlytics as non-fatal errors with their codes, descriptions and places in the source code.
///
/// Usage Example:
/// ```swift
/// @main
/// struct MyApp: App {
///     @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
///     @Environment(\.scenePhase) var scenePhase
///
///     let store: EnvironmentStore<AppState, AppEnvironment>
///
///     init() {
///         store = EnvironmentStore(
///             initial: AppState(),
///             loggers: [.crashlytics] // Using CrashlyticsLogger
///         )
///     }
/// }
/// ```
///
/// You can also customize `CrashlyticsLogger` by providing custom filters or action descriptors.
public struct CrashlyticsLogger: ActionLogger {
    
    /// Filters applied to log actions. By default, it filters out silent and `UpdateFormField` actions and logs a binded action once.
    public var actionFilters: [ActionFilter]
    
    /// Describes the logged action in string format. By default, it uses `TypeNameActionDescriptor`.
    public var actionDescriptor: ActionDescriptor
    
    /// Initializes a new `CrashlyticsLogger`.
    ///
    /// - Parameters:
    ///   - actionFilters: An array of filters to apply to actions. Defaults to filtering out silent and `UpdateFormField` actions.
    ///   - actionDescriptor: A descriptor that formats actions as strings. Defaults to `TypeNameActionDescriptor`.
    public init(
        actionFilters: [ActionFilter] = [.default, UpdateFormFieldActionFilter()],
        actionDescriptor: ActionDescriptor = TypeNameActionDescriptor()
    ) {
        self.actionFilters = actionFilters
        self.actionDescriptor = actionDescriptor
    }
    
    /// Logs the given action to Firebase Crashlytics.
    ///
    /// - Parameters:
    ///   - action: The action to be logged.
    ///   - description: A string description of the action.
    ///
    /// Every action is first added to the Crashlytics action log. Then the following cases are also recorded as non-fatal errors:
    /// - `Actions.Error` with its code, the description, the type of the error ID and the file, function and line, as an `NSError`.
    ///   An error with a message and no code has the code 0, and its file and function are in the domain.
    /// - `Actions.ApplicationDidReceiveMemoryWarning`, as an `NSError`.
    public func log(_ action: LoggingAction, description: String) {
        // Log the action itself, including errors and memory warnings, so it is part of the action log
        Crashlytics.crashlytics().log(description)

        if let error = nonFatalError(for: action, description: description) {
            Crashlytics.crashlytics().record(error: error)
        }
    }
    
    /// Creates the error that is recorded for the given action.
    ///
    /// - Parameters:
    ///   - action: The action to be logged.
    ///   - description: A string description of the action.
    /// - Returns: An `NSError` for errors and memory warnings, `nil` for every other action.
    func nonFatalError(for action: LoggingAction, description: String) -> NSError? {
        switch action.value {
        case let errorAction as Actions.Error:
            // Only the name of the file, because its path has a user name of the build machine
            let file = (action.fileName as NSString).lastPathComponent
            
            // Prepare error information to log with Crashlytics
            let userInfo: [String: Any] = [
                NSLocalizedDescriptionKey: description,
                "error_id": "\(type(of: errorAction.id.base))",
                "file": file,
                "function": action.functionName,
                "line": action.lineNumber
            ]
            
            // Crashlytics groups errors by domain and code, so without an own code the place keeps different errors apart.
            // The line is not in the domain, because it changes with every release
            return NSError(
                domain: errorAction.ownCode == nil ? "Actions.Error.\(file).\(action.functionName)" : "Actions.Error",
                code: errorAction.ownCode ?? 0,
                userInfo: userInfo
            )
            
        case is Actions.ApplicationDidReceiveMemoryWarning:
            // Log memory warnings as NSError
            return NSError(
                domain: "Actions.ApplicationDidReceiveMemoryWarning",
                code: 101,
                userInfo: nil
            )
            
        default:
            return nil
        }
    }
}

/// Extension for `ActionLogger` to easily access `CrashlyticsLogger` as the default logger.
public extension ActionLogger where Self == CrashlyticsLogger {
    
    /// A convenience property to instantiate `CrashlyticsLogger`.
    ///
    /// Example usage:
    /// ```swift
    /// let logger: ActionLogger = .crashlytics
    /// ```
    static var crashlytics: ActionLogger { CrashlyticsLogger() }
}
