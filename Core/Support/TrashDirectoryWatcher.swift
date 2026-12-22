// Production refreshes the Trash on activation and explicit actions only.
protocol TrashDirectoryObserving: AnyObject {
    func start(onChange: @escaping @MainActor () -> Void)
    func stop()
}
