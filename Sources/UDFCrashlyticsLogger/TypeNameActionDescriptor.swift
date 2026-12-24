import UDF

/// `TypeNameActionDescriptor` describes an action by its name only, so no value of the action is sent.
///
/// The text is the type name of the action, for example `DidLoadItem<User>`.
/// For `Actions.Error` it is the type and the code, for example `Actions.Error code 401`,
/// or `Actions.Error without a code` if the error has a message and no code.
public struct TypeNameActionDescriptor: ActionDescriptor {
    
    /// Initializes a new instance of `TypeNameActionDescriptor`.
    public init() {}
    
    /// Returns the name of the given action.
    ///
    /// - Parameter action: The action to be described.
    /// - Returns: The type name of the action, and the code if the action is `Actions.Error`.
    public func description(for action: LoggingAction) -> String {
        switch action.value {
        case let errorAction as Actions.Error:
            if let code = errorAction.ownCode {
                "Actions.Error code \(code)"
            } else {
                "Actions.Error without a code"
            }
        default:
            "\(type(of: action.value))"
        }
    }
}
