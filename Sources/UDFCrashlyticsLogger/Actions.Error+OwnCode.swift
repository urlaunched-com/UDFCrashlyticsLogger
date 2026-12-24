import UDF

extension Actions.Error {
    /// The code that was given to the error, `nil` if the error has a message, also an empty one, and no code.
    ///
    /// UDF takes the hash of the message as the code of such an error. Swift makes a new hash at every launch,
    /// so the number says nothing and would start a new issue in Crashlytics each time.
    var ownCode: Int? {
        // UDF drops an empty message but takes the code from it, so no message is compared as an empty one
        code == (error ?? "").hashValue ? nil : code
    }
}
