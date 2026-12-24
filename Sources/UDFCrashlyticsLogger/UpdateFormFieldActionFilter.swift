import UDF

/// `UpdateFormFieldActionFilter` is a custom action filter that ignores all actions related to form field updates, specifically actions that contain "UpdateFormField" in the name of their type.
///
/// This filter is useful when logging actions in an application but you want to exclude the `UpdateFormField` actions from being logged, as they may be frequent and unnecessary to track.
/// Only the type is checked: an action is still logged when one of its values contains "UpdateFormField".
open class UpdateFormFieldActionFilter: @unchecked Sendable, ActionFilter {
    
    /// Initializes a new instance of `UpdateFormFieldActionFilter`.
    public init() {}
    
    /// Determines whether the given `LoggingAction` should be included in logging.
    ///
    /// - Parameter action: The action to check.
    /// - Returns: `true` if the action should be logged, `false` if the action should be excluded (i.e., if its type is `UpdateFormField`).
    open func include(action: LoggingAction) -> Bool {
        !isFormFieldUpdate(action.value)
    }
    
    private func isFormFieldUpdate(_ action: any Action) -> Bool {
        if "\(type(of: action))".contains("UpdateFormField") {
            return true
        }
        
        // UDF also logs the wrapper of a binded action, and its type is internal, so the action inside is read with Mirror
        guard let innerAction = Mirror(reflecting: action).descendant("value") as? any Action else {
            return false
        }
        return isFormFieldUpdate(innerAction)
    }
}
