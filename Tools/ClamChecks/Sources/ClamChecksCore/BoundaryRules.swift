/// Who is judged by the check `boundaries`: a target of a package under `Packages/`, the app
/// target (the folder `App/`) or the UI tests (the folder `UITests/`).
enum BoundarySubject: Equatable {
  case target(name: String, isTest: Bool)
  case app
  case uiTests

  var isTest: Bool {
    switch self {
    case .target(_, let isTest): return isTest
    case .app: return false
    case .uiTests: return true
    }
  }

  /// How a message names the subject.
  var label: String {
    switch self {
    case .target(let name, let isTest): return (isTest ? "test target " : "target ") + name
    case .app: return "the app target"
    case .uiTests: return "the UI tests"
    }
  }

  /// The verb in the form that fits `label`: "imports", but "the UI tests import".
  func verb(_ base: String) -> String {
    self == .uiTests ? base : base + "s"
  }
}

extension LayerTable {
  /// The name that a test target adds to the name of its module.
  static let testSuffix = "Tests"

  /// The module that a target stands for: a test target stands for the module it tests, which is
  /// its name without `Tests` at the end.
  static func module(ofTarget name: String, isTest: Bool) -> String {
    guard isTest, name.hasSuffix(testSuffix) else {
      return name
    }
    return String(name.dropLast(testSuffix.count))
  }

  /// The row that a module belongs to. An exact name wins over the start of a name (`SourceAPI`
  /// over `Source`), and a longer start wins over a shorter one. Nil when no row fits.
  func row(forModule name: String) -> LayerRow? {
    if let exact = rows.first(where: { $0.modules.contains(.exact(name)) }) {
      return exact
    }
    var best: (row: LayerRow, length: Int)?
    for row in rows {
      for case .prefix(let start) in row.modules where name.hasPrefix(start) {
        if best == nil || start.count > best!.length {
          best = (row, start.count)
        }
      }
    }
    return best?.row
  }

  func matches(_ selector: ModuleSelector, module: String) -> Bool {
    switch selector {
    case .exact(let name): return module == name
    case .prefix(let start): return module.hasPrefix(start)
    case .layer(let layer): return row(forModule: module)?.layer == layer
    }
  }

  func allows(_ row: LayerRow, toImport module: String) -> Bool {
    switch row.mayImport {
    case .everything: return true
    case .only(let selectors): return selectors.contains { matches($0, module: module) }
    }
  }

  /// The row that holds the subject to its imports: the row of its module. The UI tests have
  /// none.
  func row(for subject: BoundarySubject, appModule: String) -> LayerRow? {
    switch subject {
    case .target(let name, let isTest):
      return row(forModule: Self.module(ofTarget: name, isTest: isTest))
    case .app: return row(forModule: appModule)
    case .uiTests: return nil
    }
  }
}

/// How a subject uses a module: its manifest names it as a dependency, or a file imports it.
enum UseKind {
  case dependency
  case `import`

  func verb(for subject: BoundarySubject) -> String {
    self == .dependency ? subject.verb("depend") + " on" : subject.verb("import")
  }
}

/// What the rules about concrete modules and modules made for tests say about the use of a module.
enum UseVerdict: Equatable {
  /// The module is no concrete module and not made for tests.
  case notApplicable
  /// The subject may use the module, whatever its row says.
  case granted
  case refused(String)
}

/// The rules of ADR-0002 that the check holds, as pure functions of the table.
struct BoundaryRules {
  let table: LayerTable
  /// The name of the module whose row holds the app target.
  let appModule: String
  /// The names of the targets of the packages under `Packages/`: an import of one of them is an
  /// import of a project module, any other import is one of a framework.
  let projectModules: Set<String>

  static let reexportRule = 6

  /// Rules 1 and 2 and the mark "made for tests", for a subject that depends on or imports
  /// `module`.
  func useVerdict(of module: String, by subject: BoundarySubject, _ use: UseKind) -> UseVerdict {
    guard let moduleRow = table.row(forModule: module) else {
      return .notApplicable
    }
    if moduleRow.madeForTests {
      return subject.isTest
        ? .granted
        : .refused(
          "\(subject.label) \(use.verb(for: subject)) \(module), a module made for tests, and is no test target"
        )
    }
    guard let concrete = table.concreteLayers.first(where: { $0.layer == moduleRow.layer }) else {
      return .notApplicable
    }
    switch subject {
    case .app:
      return .granted
    case .uiTests:
      return testExceptionGrants(module, to: nil)
        ? .granted : .refused(concreteMessage(concrete, module, subject, use))
    case .target(let name, let isTest):
      if isTest && testExceptionGrants(module, to: name) {
        return .granted
      }
      return .refused(concreteMessage(concrete, module, subject, use))
    }
  }

  private func concreteMessage(
    _ concrete: ConcreteLayer, _ module: String, _ subject: BoundarySubject, _ use: UseKind
  ) -> String {
    "rule \(concrete.rule) of ADR-0002: \(subject.label) \(use.verb(for: subject)) the \(concrete.noun) "
      + module
  }

  /// True when an exception for tests lets the test target named `testTarget` use the module; the
  /// UI tests have no name of a module's test target, so only the exceptions for every test target
  /// can let them.
  private func testExceptionGrants(_ module: String, to testTarget: String?) -> Bool {
    table.testExceptions.contains { exception in
      switch exception {
      case .anyTestTarget(let selector):
        return table.matches(selector, module: module)
      case .onlyTheTestTargetOf(let selector):
        return table.matches(selector, module: module)
          && testTarget == module + LayerTable.testSuffix
      }
    }
  }

  // MARK: Targets

  /// The violations of the manifests: rules 1 and 2, the mark "made for tests", and a target that
  /// fits no row. Each is reported at the manifest of the target's package.
  func targetViolations(in graph: [BoundaryTarget], check: String) -> [Violation] {
    var violations: [Violation] = []
    for (index, target) in graph.enumerated() where target.held {
      let moduleName = LayerTable.module(ofTarget: target.name, isTest: target.isTest)
      guard table.row(forModule: moduleName) != nil else {
        violations.append(
          Violation(
            path: target.manifestPath, position: nil, check: check,
            message:
              "the layer table of ADR-0002: \(target.label) fits no row; a new module gets its row first"
          ))
        continue
      }
      let subject = BoundarySubject.target(name: target.name, isTest: target.isTest)
      for (reached, through) in closure(of: index, in: graph) {
        let module = graph[reached].name
        if case .refused(let message) = useVerdict(of: module, by: subject, .dependency) {
          let how = through.map { " (through \($0))" } ?? ""
          violations.append(
            Violation(
              path: target.manifestPath, position: nil, check: check, message: message + how))
        }
      }
    }
    return violations
  }

  /// Every target that `start` depends on, directly or not, in the order a breadth-first walk
  /// finds them, with the name of the direct dependency it was reached through (nil for a direct
  /// dependency).
  private func closure(of start: Int, in graph: [BoundaryTarget]) -> [(Int, String?)] {
    var seen: Set<Int> = [start]
    var found: [(Int, String?)] = []
    var queue: [(index: Int, through: String?)] = graph[start].dependencies.map {
      ($0, nil)
    }
    var position = 0
    while position < queue.count {
      let (index, through) = queue[position]
      position += 1
      guard seen.insert(index).inserted else {
        continue
      }
      found.append((index, through))
      for next in graph[index].dependencies {
        queue.append((next, through ?? graph[index].name))
      }
    }
    return found
  }

  // MARK: Imports

  /// The messages for one import declaration of a file of `subject`.
  func importMessages(for declaration: ImportDeclaration, by subject: BoundarySubject) -> [String] {
    var messages: [String] = []
    let module = declaration.module
    if declaration.isExported {
      messages.append(
        "rule \(Self.reexportRule) of ADR-0002: \(subject.label) \(subject.verb("re-export")) \(module) with "
          + "@_exported import")
    }
    let row = table.row(for: subject, appModule: appModule)
    if projectModules.contains(module) {
      switch useVerdict(of: module, by: subject, .import) {
      case .granted:
        return messages
      case .refused(let message):
        messages.append(message)
        return messages
      case .notApplicable:
        break
      }
      guard let row, module != ownModule(of: subject), !table.allows(row, toImport: module) else {
        return messages
      }
      let reason =
        row.deniedImports.first { $0.modules.contains { table.matches($0, module: module) } }
        .map { "rule \($0.rule) of ADR-0002" } ?? "the layer table of ADR-0002"
      messages.append(
        "\(reason): \(subject.label) \(subject.verb("import")) \(module), which the layer \(row.layer) may not import"
      )
    } else if let row, row.neverImportsFrameworks.contains(module) {
      messages.append(
        "rule \(table.frameworkRule) of ADR-0002: \(subject.label) \(subject.verb("import")) the framework "
          + "\(module), which the layer \(row.layer) never imports")
    }
    return messages
  }

  /// The module a subject stands for: the module that a test target tests, or the target itself.
  private func ownModule(of subject: BoundarySubject) -> String? {
    guard case .target(let name, let isTest) = subject else {
      return nil
    }
    return LayerTable.module(ofTarget: name, isTest: isTest)
  }
}
