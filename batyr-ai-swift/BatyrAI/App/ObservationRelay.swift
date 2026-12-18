import Observation

@MainActor
final class ObservationRelay {
    private var armed = true

    func watch(_ apply: @escaping @MainActor () -> Void) {
        guard armed else { return }
        withObservationTracking {
            apply()
        } onChange: { [weak self] in
            Task { @MainActor in
                self?.watch(apply)
            }
        }
    }

    func stop() {
        armed = false
    }
}
