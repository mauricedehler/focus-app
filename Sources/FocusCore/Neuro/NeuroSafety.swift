import Foundation

/// Safety sentences shared by all neurodrills (German UI copy, approved V4). Every drill adds them to its own,
/// unchanged safety texts; see `ConvergenceInstructions.safetyItems` and `PeripheralInstructions.*SafetyItems`.
public enum NeuroSafety {
    /// Urgent: sudden persistent double vision or accompanying neurological symptoms.
    public static let urgent = "Suche sofort ärztliche Hilfe, wenn plötzlich anhaltende Doppelbilder auftreten oder Symptome wie "
        + "Lähmungen, Taubheitsgefühle, Sprach- oder Gleichgewichtsstörungen oder plötzliche starke Kopfschmerzen hinzukommen – "
        + "im Notfall über den Notruf 112."
    /// Recurring or persistent double vision: specialist examination.
    public static let recurringDoubleVision = "Treten Doppelbilder wiederholt auf oder halten sie an, lass sie augenärztlich oder orthoptisch abklären."
}
