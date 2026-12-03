import Foundation

/// A rule of `docs/architecture/CONTRACTS.md` that a case of the suite holds: the rules whose
/// column "Held by" names the suite.
public enum ContractRule: String, Hashable, Sendable, CaseIterable, CustomStringConvertible {
  case ms1 = "MS-1"
  case ms4 = "MS-4"
  case ms7 = "MS-7"
  case ms9 = "MS-9"
  case ms10 = "MS-10"
  case ms11 = "MS-11"
  case ms12 = "MS-12"
  case ms13 = "MS-13"
  case ms14 = "MS-14"
  case ms16 = "MS-16"
  case ms17 = "MS-17"
  case ms19 = "MS-19"
  case ms20 = "MS-20"
  case ms21 = "MS-21"
  case ms22 = "MS-22"
  case ms23 = "MS-23"
  case ms24 = "MS-24"
  case id1 = "ID-1"
  case id2 = "ID-2"
  case id4 = "ID-4"
  case id5 = "ID-5"
  case id6 = "ID-6"

  public var description: String { rawValue }
}

/// What a case throws when the source breaks a rule: the rule, and what the case saw.
///
/// A case names the rule of the call that misbehaved. Mostly that is a rule of the case's row; for
/// a call the case needs on the way it can be another one: a locator of the fixture that does not
/// resolve is MS-12 in every case.
public struct ContractViolation: Error, Hashable, Sendable, CustomStringConvertible {
  /// The rule the source broke.
  public let rule: ContractRule
  /// What the case saw, for the person who reads the failure.
  public let observation: String

  public init(_ rule: ContractRule, _ observation: String) {
    self.rule = rule
    self.observation = observation
  }

  public var description: String { "\(rule): \(observation)" }
}
