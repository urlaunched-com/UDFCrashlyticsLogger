import os
import SwiftUI
import Testing
import UDF
import UDFSwiftTesting
@testable import UDFCrashlyticsLogger

@MainActor
@Suite struct CrashlyticsLoggerTests {
    // MARK: - Default text

    @Test("The default text is the name of the action", arguments: [
        (DidSignIn(token: "test-token"), "DidSignIn"),
        (DidSignIn(token: "test-token").with(animation: .default), "DidSignIn"),
        (Actions.DidLoadItem(item: User(token: "test-token"), id: "test-token"), "DidLoadItem<User>"),
        (Actions.DidLoadItems(items: [User(token: "test-token")], id: "test-token"), "DidLoadItems<User>"),
        (Actions.Message(message: "test-token", id: "test-token"), "Message"),
        (Actions.ApplicationDidReceiveMemoryWarning(), "ApplicationDidReceiveMemoryWarning"),
    ] as [(any Action, String)])
    func defaultText(action: any Action, name: String) async {
        let records = await record(action)

        #expect(records.map(\.description) == [name])
    }

    @Test("The default text of an error is its type and code")
    func defaultErrorText() async {
        let records = await record(Actions.Error(error: "test-token", id: "test-token", code: 401, meta: ["token": "test-token"]))

        #expect(records.map(\.description) == ["Actions.Error code 401"])
    }

    @Test("Every action of a group is logged by its name")
    func groupedActions() async {
        let records = await record(ActionGroup(actions: [DidSignIn(token: "test-token"), Actions.Message(message: "test-token", id: 1)]))

        #expect(records.map(\.description).sorted() == ["DidSignIn", "Message"])
    }

    @Test("A binded action is logged once, by the name of the action inside")
    func bindedAction() async {
        let records = await record(DidSignIn(token: "test-token").binded(to: ItemContainer.self, by: "test-token"))

        #expect(records.map(\.description) == ["DidSignIn"])
    }

    // MARK: - Recorded errors

    @Test("The recorded error keeps its domain and code and has no values of the action")
    func recordedError() async throws {
        let records = await record(Actions.Error(error: "test-token", id: "test-token", code: 401, meta: ["token": "test-token"]))
        let error = try #require(records.first?.error)

        #expect(error.domain == "Actions.Error")
        #expect(error.code == 401)
        #expect(error.localizedDescription == "Actions.Error code 401")
        #expect(error.userInfo["error_id"] as? String == "String")
        #expect("\(error.userInfo)".contains("test-token") == false)
    }

    @Test("An own code is recorded as it is, in the domain of all errors", arguments: [
        (Actions.Error(id: "test-token"), -1001),
        (Actions.Error(error: "test-token", id: "test-token", code: -1001), -1001),
        (Actions.Error(error: "test-token", id: "test-token", code: 401), 401),
        (Actions.Error(error: "test-token", id: "test-token", code: 0), 0),
    ])
    func ownCode(action: Actions.Error, code: Int) async throws {
        let record = try #require(await record(action).first)

        #expect(record.description == "Actions.Error code \(code)")
        #expect(record.error?.domain == "Actions.Error")
        #expect(record.error?.code == code)
    }

    @Test("An error without a code is recorded with the code 0 and its file and function in the domain", arguments: ["test-token", ""])
    func errorWithoutCode(message: String) async throws {
        let action = Actions.Error(error: message, id: "test-token")
        let record = try #require(await record(action).first)

        #expect(record.description == "Actions.Error without a code")
        #expect(record.error?.domain == "Actions.Error.CrashlyticsLoggerTests.swift.errorWithoutCode(message:)")
        #expect(record.error?.code == 0)
    }

    @Test("Errors without a code are grouped by their place, not by their message")
    func groupingWithoutCode() async throws {
        func loadUser(error: String) async throws -> NSError {
            try #require(await record(Actions.Error(error: error, id: "test-token")).first?.error)
        }
        func loadPosts(error: String) async throws -> NSError {
            try #require(await record(Actions.Error(error: error, id: "test-token")).first?.error)
        }

        let error = try await loadUser(error: "no connection")
        let samePlace = try await loadUser(error: "timed out")
        let otherPlace = try await loadPosts(error: "no connection")

        #expect(error.domain == samePlace.domain)
        #expect(error.code == samePlace.code)
        #expect(error.domain != otherPlace.domain)
    }

    @Test("The recorded error has its place and no values of the action", arguments: [
        Actions.Error(error: "test-token", id: "test-token", code: 401, meta: ["token": "test-token"]),
        Actions.Error(error: "test-token", id: "test-token", meta: ["token": "test-token"]),
    ])
    func recordedPlace(action: Actions.Error) async throws {
        let line = #line + 1
        let error = try #require(await record(action).first?.error)

        #expect(error.userInfo["file"] as? String == "CrashlyticsLoggerTests.swift")
        #expect(error.userInfo["function"] as? String == "recordedPlace(action:)")
        #expect(error.userInfo["line"] as? Int == line)

        let sentText = "\(error.domain) \(error.userInfo)"
        #expect(sentText.contains("test-token") == false)
        #expect(sentText.contains("/") == false)
    }

    @Test("An error of an effect is recorded with the place of the middleware")
    func effectError() async throws {
        let recordingLogger = RecordingLogger(logger: .crashlytics)
        let store = EnvironmentStore(initial: AppState(), logger: recordingLogger)
        store.subscribe(SignInMiddleware.self)

        store.dispatch(DidSignIn(token: "test-token"))

        let success = await waitForMainActorCondition { recordingLogger.records.contains { $0.error != nil } }
        #expect(success)

        let record = try #require(recordingLogger.records.last)
        #expect(record.description == "Actions.Error without a code")
        #expect(record.error?.domain == "Actions.Error.CrashlyticsLoggerTests.swift.reduce(_:for:)")
        #expect(record.error?.code == 0)
        #expect(record.error?.userInfo["file"] as? String == "CrashlyticsLoggerTests.swift")
        #expect(record.error?.userInfo["function"] as? String == "reduce(_:for:)")
    }

    @Test("A memory warning is recorded with its domain and code")
    func recordedMemoryWarning() async throws {
        let records = await record(Actions.ApplicationDidReceiveMemoryWarning())
        let error = try #require(records.first?.error)

        #expect(error.domain == "Actions.ApplicationDidReceiveMemoryWarning")
        #expect(error.code == 101)
        #expect(error.userInfo.isEmpty)
    }

    @Test("Other actions are not recorded as errors")
    func notRecordedAction() async {
        let records = await record(DidSignIn(token: "test-token"))

        #expect(records.count == 1)
        #expect(records.allSatisfy { $0.error == nil })
    }

    // MARK: - Default filters

    @Test("Form fields and silent actions are left out", arguments: [
        Actions.UpdateFormField(keyPath: \TestForm.title, value: "test-token"),
        Actions.UpdateFormField(keyPath: \TestForm.title, value: "test-token").binded(to: ItemContainer.self, by: "id"),
        DidSignIn(token: "test-token").silent(),
        Actions.Error(error: "test-token", id: "test-token", code: 401).silent(),
    ] as [any Action])
    func leftOutActions(action: any Action) async {
        let records = await record(action)

        #expect(records.map(\.description) == [])
    }

    @Test("An action is logged when only its value has the name of a form field action")
    func valueWithFilteredName() async {
        let records = await record(Actions.Message(message: "UpdateFormField", id: "UpdateFormField"))

        #expect(records.map(\.description) == ["Message"])
    }

    // MARK: - Own descriptor and filters

    @Test("An own descriptor is used for the text and for the recorded error")
    func ownDescriptor() async throws {
        let logger = CrashlyticsLogger(actionDescriptor: StringDescribingActionDescriptor())
        let action = Actions.Error(error: "some error", id: "some id", code: 401)
        let record = try #require(await record(action, by: logger).first)

        #expect(record.description.contains("some error"))
        #expect(record.error?.localizedDescription == record.description)
    }

    @Test("Own filters replace the default ones")
    func ownFilters() async {
        let logger = CrashlyticsLogger(actionFilters: [MessageOnlyFilter()])

        #expect(await record(Actions.Message(message: "some text", id: 1).silent(), by: logger).count == 1)
        #expect(await record(DidSignIn(token: "test-token"), by: logger).isEmpty)
    }

    @Test("The form field filter alone leaves out a binded form field too")
    func bindedFormFieldWithOwnFilters() async {
        let logger = CrashlyticsLogger(
            actionFilters: [UpdateFormFieldActionFilter()],
            actionDescriptor: StringDescribingActionDescriptor()
        )
        let action = Actions.UpdateFormField(keyPath: \TestForm.title, value: "test-token").binded(to: ItemContainer.self, by: "id")

        #expect(await record(action, by: logger).isEmpty)
    }
}

// MARK: - Help Methods
private extension CrashlyticsLoggerTests {
    /// Dispatches the action to a real store and returns what the logger would send for it.
    func record(
        _ action: some Action,
        by logger: ActionLogger = .crashlytics,
        fileName: String = #file,
        functionName: String = #function,
        lineNumber: Int = #line
    ) async -> [RecordingLogger.Record] {
        let recordingLogger = RecordingLogger(logger: logger)
        let store = EnvironmentStore(initial: AppState(), logger: recordingLogger)

        store.dispatch(action, fileName: fileName, functionName: functionName, lineNumber: lineNumber)
        store.dispatch(Actions.UpdateFormField(keyPath: \TestForm.isFinished, value: true))

        let success = await waitForMainActorCondition { store.state.testForm.isFinished }
        #expect(success)

        return recordingLogger.records
    }
}

/// Uses the filters and the descriptor of `CrashlyticsLogger`, but keeps the result instead of sending it.
private final class RecordingLogger: ActionLogger, @unchecked Sendable {
    struct Record {
        let description: String
        let error: NSError?
    }

    let actionFilters: [ActionFilter]
    let actionDescriptor: ActionDescriptor

    private let logger: ActionLogger
    private let lock = OSAllocatedUnfairLock(uncheckedState: [Record]())

    var records: [Record] {
        lock.withLockUnchecked { $0 }
    }

    init(logger: ActionLogger) {
        self.logger = logger
        self.actionFilters = logger.actionFilters
        self.actionDescriptor = logger.actionDescriptor
    }

    func log(_ action: LoggingAction, description: String) {
        let error = (logger as? CrashlyticsLogger)?.nonFatalError(for: action, description: description)
        lock.withLockUnchecked { $0.append(Record(description: description, error: error)) }
    }
}

private struct MessageOnlyFilter: ActionFilter {
    func include(action: LoggingAction) -> Bool {
        action.value is Actions.Message
    }
}

private struct User: Equatable, Sendable {
    let token: String
}

private struct DidSignIn: Action {
    let token: String
}

private struct SignInError: Error {}

private final class SignInMiddleware: Middleware<AppState>, @unchecked Sendable {
    var environment: Void!

    func reduce(_ action: some Action, for state: AppState) {
        if action is DidSignIn {
            execute(flowId: "test-token", cancellation: "signIn") { _ in
                throw SignInError()
            }
        }
    }
}

private struct TestForm: UDF.Form {
    var title = ""
    var isFinished = false
}

private struct AppState: AppReducer {
    var testForm = TestForm()

    @BindableReducer(TestForm.self, bindedTo: ItemContainer.self)
    var itemForm
}

private struct ItemContainer: BindableContainer {
    typealias ContainerComponent = ItemComponent

    let id: String

    func scope(for state: AppState) -> Scope {
        state.itemForm[id]
    }

    func map(store: EnvironmentStore<AppState>) -> ItemComponent.Props {
        .init()
    }
}

private struct ItemComponent: Component {
    struct Props {}

    var props: Props

    var body: some View {
        EmptyView()
    }
}
