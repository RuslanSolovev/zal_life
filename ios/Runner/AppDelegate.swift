import Flutter
import UIKit
import HealthKit

@main
@objc class AppDelegate: FlutterAppDelegate {

    private let healthStore = HKHealthStore()
    private var stepObserverQuery: HKObserverQuery?
    private var stepChannel: FlutterMethodChannel?

    private let snapshotKey = "zal_life.ios_healthkit_steps"

    override func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {

        GeneratedPluginRegistrant.register(with: self)

        let launchResult = super.application(
            application,
            didFinishLaunchingWithOptions: launchOptions
        )

        configureStepChannel()
        installStepObserver()

        return launchResult
    }

    // MARK: - Flutter channel

    private func configureStepChannel() {
        guard let controller = window?.rootViewController as? FlutterViewController else {
            print("[ZAL STEPS] FlutterViewController not found")
            return
        }

        let channel = FlutterMethodChannel(
            name: "com.example.zal_life/ios_health",
            binaryMessenger: controller.binaryMessenger
        )

        stepChannel = channel

        channel.setMethodCallHandler { [weak self] call, result in
            guard let self = self else {
                result(FlutterError(
                    code: "UNAVAILABLE",
                    message: "Step counter unavailable",
                    details: nil
                ))
                return
            }

            switch call.method {

            case "isAvailable":
                result(HKHealthStore.isHealthDataAvailable())

            case "requestAuthorization":
                self.requestStepAuthorization(result: result)

            case "refreshToday":
                self.refreshToday(result: result)

            case "readCachedToday":
                result(self.readCachedToday())

            default:
                result(FlutterMethodNotImplemented)
            }
        }
    }

    // MARK: - HealthKit authorization

    private var stepType: HKQuantityType? {
        HKObjectType.quantityType(forIdentifier: .stepCount)
    }

    private func requestStepAuthorization(result: @escaping FlutterResult) {

        guard HKHealthStore.isHealthDataAvailable(),
              let stepType = stepType else {

            DispatchQueue.main.async {
                result(FlutterError(
                    code: "HEALTHKIT_UNAVAILABLE",
                    message: "HealthKit is unavailable on this device",
                    details: nil
                ))
            }
            return
        }

        healthStore.requestAuthorization(
            toShare: [],
            read: [stepType]
        ) { [weak self] _, error in

            guard let self = self else { return }

            if let error = error {
                DispatchQueue.main.async {
                    result(FlutterError(
                        code: "HEALTHKIT_AUTH_ERROR",
                        message: error.localizedDescription,
                        details: nil
                    ))
                }
                return
            }

            print("[ZAL STEPS] HealthKit authorization request completed")

            self.enableBackgroundDelivery { enabled, deliveryError in

                self.fetchTodaySnapshot { snapshot in

                    DispatchQueue.main.async {

                        var response: [String: Any] = snapshot ?? [
                            "date": self.dateKey(for: Date()),
                            "steps": 0,
                            "hourly": [String: Int]()
                        ]

                        response["backgroundDeliveryEnabled"] = enabled
                        response["backgroundDeliveryError"] = deliveryError ?? ""

                        result(response)
                    }
                }
            }
        }
    }

    // MARK: - Background delivery

    private func enableBackgroundDelivery(
        completion: @escaping (Bool, String?) -> Void
    ) {

        guard let stepType = stepType else {
            completion(false, "Step type unavailable")
            return
        }

        healthStore.enableBackgroundDelivery(
            for: stepType,
            frequency: .hourly
        ) { success, error in

            if success {
                print("[ZAL STEPS] Background delivery enabled")
            } else {
                print("[ZAL STEPS] Background delivery failed: \(String(describing: error))")
            }

            completion(success, error?.localizedDescription)
        }
    }

    // MARK: - Observer

    private func installStepObserver() {

        guard stepObserverQuery == nil,
              let stepType = stepType,
              HKHealthStore.isHealthDataAvailable() else {
            return
        }

        let query = HKObserverQuery(
            sampleType: stepType,
            predicate: nil
        ) { [weak self] _, completionHandler, error in

            guard let self = self else {
                completionHandler()
                return
            }

            if let error = error {
                print("[ZAL STEPS] Observer error: \(error.localizedDescription)")
                completionHandler()
                return
            }

            print("[ZAL STEPS] HealthKit background update received")

            self.fetchTodaySnapshot { snapshot in

                if let snapshot = snapshot {

                    self.saveSnapshot(snapshot)

                    DispatchQueue.main.async {
                        self.stepChannel?.invokeMethod(
                            "onHealthSteps",
                            arguments: snapshot
                        )
                    }
                }

                // Обязательно сообщаем HealthKit, что обработка завершена.
                completionHandler()
            }
        }

        stepObserverQuery = query
        healthStore.execute(query)

        print("[ZAL STEPS] Observer installed")
    }

    // MARK: - Today's statistics

    private func refreshToday(result: @escaping FlutterResult) {

        fetchTodaySnapshot { snapshot in

            DispatchQueue.main.async {
                if let snapshot = snapshot {
                    result(snapshot)
                } else {
                    result(FlutterError(
                        code: "STEPS_QUERY_ERROR",
                        message: "Unable to fetch today's steps",
                        details: nil
                    ))
                }
            }
        }
    }

    private func fetchTodaySnapshot(
        completion: @escaping ([String: Any]?) -> Void
    ) {

        guard let stepType = stepType else {
            completion(nil)
            return
        }

        let calendar = Calendar.current
        let now = Date()
        let start = calendar.startOfDay(for: now)

        let predicate = HKQuery.predicateForSamples(
            withStart: start,
            end: now,
            options: .strictStartDate
        )

        var interval = DateComponents()
        interval.hour = 1

        let query = HKStatisticsCollectionQuery(
            quantityType: stepType,
            quantitySamplePredicate: predicate,
            options: .cumulativeSum,
            anchorDate: start,
            intervalComponents: interval
        )

        query.initialResultsHandler = { [weak self] _, collection, error in

            guard let collection = collection else {
                print("[ZAL STEPS] Statistics error: \(String(describing: error))")
                completion(nil)
                return
            }

            var hourly: [String: Int] = [:]

            collection.enumerateStatistics(
                from: start,
                to: now
            ) { statistics, _ in

                let hour = calendar.component(
                    .hour,
                    from: statistics.startDate
                )

                let value = Int(
                    (statistics.sumQuantity()?.doubleValue(for: .count()) ?? 0).rounded()
                )

                hourly[String(hour)] = value
            }

            let total = hourly.values.reduce(0, +)

            let payload: [String: Any] = [
                "date": self?.dateKey(for: now) ?? "",
                "steps": total,
                "hourly": hourly
            ]

            self?.saveSnapshot(payload)

            print("[ZAL STEPS] Today's steps: \(total)")

            completion(payload)
        }

        healthStore.execute(query)
    }

    // MARK: - Persistence

    private func dateKey(for date: Date) -> String {

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar.current
        formatter.timeZone = TimeZone.current
        formatter.dateFormat = "yyyy-MM-dd"

        return formatter.string(from: date)
    }

    private func saveSnapshot(_ snapshot: [String: Any]) {
        UserDefaults.standard.set(snapshot, forKey: snapshotKey)
    }

    private func readCachedToday() -> [String: Any]? {

        guard let snapshot = UserDefaults.standard.dictionary(
            forKey: snapshotKey
        ) else {
            return nil
        }

        guard let savedDate = snapshot["date"] as? String,
              savedDate == dateKey(for: Date()) else {
            return nil
        }

        return snapshot
    }
}