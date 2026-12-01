import Foundation

/// The command `release-guard`: the conditions that a delivery to TestFlight checks before
/// anything is built (spec E-01, "TestFlight delivery", step 1). `make lint` does not run it.
///
/// - `clam-checks release-guard` reports: the snapshot id of the tree and, for each of the last
///   three conditions, whether it holds and why not. Its exit status is 0 when every result is
///   determinate, whatever they say, and 2 when the tool cannot tell one (see below).
/// - `clam-checks release-guard <id>` guards: no output and exit status 0 when all four
///   conditions hold; otherwise one line for each condition that does not hold, and status 1.
///
/// Exit status 2 is for what the tool cannot find out: git fails, `xcodebuild` cannot be run, or
/// the scratch folder cannot be made. The message is on standard error.
///
/// The key file is looked at with `lstat` and never opened. No message holds a value of
/// `Config/Local.xcconfig`: a message names the key that is wrong, not what it holds.
enum ReleaseGuard {
  static let name = "release-guard"
  static let settingsPath = "Config/Local.xcconfig"
  /// The four values of a delivery (spec E-01, "Project settings").
  static let keys = [
    "CLAM_TEAM_ID", "CLAM_RELEASE_PROFILE", "CLAM_ASC_KEY_ID", "CLAM_ASC_ISSUER_ID",
  ]
  static let keyIDKey = "CLAM_ASC_KEY_ID"
  /// The key file as a message names it: with the name of the key, never with the key id.
  static let keyFileShown = "~/.appstoreconnect/private_keys/AuthKey_<CLAM_ASC_KEY_ID>.p8"

  // The lines of the report form. The first is read by the delivery script.
  static let snapshotLabel = "Snapshot id: "
  static let xcodeLabel = "The selected Xcode is 27.x: "
  static let settingsLabel = "Config/Local.xcconfig gives the four values: "
  static let keyFileLabel = "The key file is in place and private: "

  static func run(
    confirmed: String?, currentDirectory: String, environment: [String: String],
    output: OutputStreams
  ) -> Int32 {
    let repository: GitRepository
    let scratch: String
    do {
      repository = try GitRepository.locate(from: currentDirectory, environment: environment)
      scratch = try makeScratchFolder(environment: environment)
    } catch {
      output.standardError("clam-checks: \(error)\n")
      return CommandLineTool.exitError
    }
    defer {
      try? FileManager.default.removeItem(atPath: scratch)
    }

    var problems: [String] = []
    var snapshot: String?
    do {
      snapshot = try SnapshotID.compute(in: repository, scratch: scratch)
    } catch {
      problems.append("\(error)")
    }
    // nil when the tool cannot tell: `xcodebuild` cannot be run.
    var xcode: [String]?
    do {
      xcode = try SelectedXcode.reasons(in: repository, scratch: scratch)
    } catch {
      problems.append("\(error)")
    }
    let settings = LocalSettings.load(root: repository.root)
    let keyFile = KeyFile.reasons(keyID: settings.values[keyIDKey], home: environment["HOME"])

    for problem in problems {
      output.standardError("clam-checks: \(problem)\n")
    }

    guard let confirmed else {
      var lines: [String] = []
      if let snapshot {
        lines.append(snapshotLabel + snapshot)
      }
      lines.append(xcodeLabel + verdict(xcode))
      lines.append(settingsLabel + verdict(settings.reasons))
      lines.append(keyFileLabel + verdict(keyFile))
      output.standardOutput(lines.map { $0 + "\n" }.joined())
      return problems.isEmpty ? CommandLineTool.exitClean : CommandLineTool.exitError
    }

    var refusals: [String] = []
    // Condition 1: the whole id as text, letter for letter.
    if let snapshot, confirmed != snapshot {
      refusals.append(
        "\(name): the confirmed id is not the snapshot id of the tree as it is now")
    }
    if let xcode, !xcode.isEmpty {
      refusals.append(
        "\(name): the selected Xcode is not 27.x: " + xcode.joined(separator: "; "))
    }
    if !settings.reasons.isEmpty {
      refusals.append(
        Violation(
          path: settingsPath, position: nil, check: name,
          message: settings.reasons.joined(separator: "; ")
        ).formatted)
    }
    if !keyFile.isEmpty {
      refusals.append("\(name): " + keyFile.joined(separator: "; "))
    }
    if !refusals.isEmpty {
      output.standardOutput(refusals.map { $0 + "\n" }.joined())
    }
    if !problems.isEmpty {
      return CommandLineTool.exitError
    }
    return refusals.isEmpty ? CommandLineTool.exitClean : CommandLineTool.exitViolations
  }

  /// `yes`, `no: <the reasons>`, or `unknown` when the tool cannot tell.
  private static func verdict(_ reasons: [String]?) -> String {
    guard let reasons else {
      return "unknown"
    }
    return reasons.isEmpty ? "yes" : "no: " + reasons.joined(separator: "; ")
  }

  /// A new folder under the temporary folder of the caller (`TMPDIR`), with a folder `tmp` that
  /// the child processes get as their own temporary folder. The caller removes it.
  static func makeScratchFolder(environment: [String: String]) throws -> String {
    let named = environment["TMPDIR"].flatMap { $0.isEmpty ? nil : $0 }
    let base = URL(fileURLWithPath: named ?? NSTemporaryDirectory(), isDirectory: true)
    let folder = base.appendingPathComponent("clam-checks-release-guard-\(UUID().uuidString)")
    do {
      try FileManager.default.createDirectory(
        at: folder.appendingPathComponent("tmp"), withIntermediateDirectories: true)
    } catch {
      throw ToolError(description: "cannot make a scratch folder: \(error.localizedDescription)")
    }
    return folder.path
  }

  /// The environment of the caller, with the temporary folder inside the scratch folder.
  static func childEnvironment(_ environment: [String: String], scratch: String) -> [String: String]
  {
    var child = environment
    child["TMPDIR"] = scratch + "/tmp"
    return child
  }

  /// The first line of what a program printed, without its line end.
  static func firstLine(_ bytes: [UInt8]) -> String {
    let line = bytes.split(separator: UInt8(ascii: "\n"), omittingEmptySubsequences: false).first
    var text = String(decoding: line ?? [], as: UTF8.self)
    if text.hasSuffix("\r") {
      text.removeLast()
    }
    return text
  }
}

/// The snapshot id of a tree: the id of the git tree that a commit of the working tree would have,
/// made the way `scripts/clean-copy.sh` makes it (spec E-01, "The clean copy"). git adds the tree
/// into a copy of the index and writes the new objects into a temporary object folder that sees
/// the real ones, so the working tree, its index and `.git` are not touched.
enum SnapshotID {
  static func compute(in repository: GitRepository, scratch: String) throws -> String {
    let environment = ReleaseGuard.childEnvironment(repository.environment, scratch: scratch)
    let index = try gitPath("index", in: repository, environment: environment, scratch: scratch)
    let objects = try gitPath("objects", in: repository, environment: environment, scratch: scratch)

    let temporaryIndex = scratch + "/index"
    let temporaryObjects = scratch + "/objects"
    do {
      try FileManager.default.createDirectory(
        atPath: temporaryObjects, withIntermediateDirectories: false)
    } catch {
      throw ToolError(description: "cannot make a folder in the scratch folder")
    }
    if FileManager.default.fileExists(atPath: index) {
      try copyKeepingTimes(index, to: temporaryIndex)
    }

    var fromTree = environment
    fromTree["GIT_INDEX_FILE"] = temporaryIndex
    fromTree["GIT_OBJECT_DIRECTORY"] = temporaryObjects
    fromTree["GIT_ALTERNATE_OBJECT_DIRECTORIES"] = objects

    _ = try git(["add", "-A"], in: repository, environment: fromTree, scratch: scratch)

    // A nested repository or a submodule has no clean copy, so the tree has no snapshot id.
    let stage = try git(
      ["ls-files", "--stage", "-z"], in: repository, environment: fromTree, scratch: scratch)
    let gitlink = Array("160000 ".utf8)
    if stage.split(separator: 0).contains(where: { $0.starts(with: gitlink) }) {
      throw ToolError(
        description: "the tree holds a submodule or a nested git repository, so it has no "
          + "clean copy and no snapshot id")
    }

    let tree = ReleaseGuard.firstLine(
      try git(["write-tree"], in: repository, environment: fromTree, scratch: scratch))
    let hexDigits = Set("0123456789abcdef")
    guard !tree.isEmpty, tree.allSatisfy({ hexDigits.contains($0) }) else {
      throw ToolError(description: "git write-tree did not print the id of a tree")
    }
    return tree
  }

  /// `git rev-parse --git-path <name>`, absolute.
  private static func gitPath(
    _ name: String, in repository: GitRepository, environment: [String: String], scratch: String
  ) throws -> String {
    let path = ReleaseGuard.firstLine(
      try git(
        ["rev-parse", "--path-format=absolute", "--git-path", name], in: repository,
        environment: environment, scratch: scratch))
    guard path.hasPrefix("/") else {
      throw ToolError(description: "git rev-parse --git-path \(name) did not print a path")
    }
    return path
  }

  /// Runs git in the root and returns what it printed; a failure throws with git's first line.
  private static func git(
    _ arguments: [String], in repository: GitRepository, environment: [String: String],
    scratch: String
  ) throws -> [UInt8] {
    let outcome = try ProcessRunner.run(
      "git", arguments, in: repository.root, environment: environment,
      standardErrorFile: scratch + "/git-standard-error")
    guard outcome.status == 0 else {
      throw ToolError(
        description: "git \(arguments.joined(separator: " ")) failed with status "
          + "\(outcome.status): \(ReleaseGuard.firstLine(outcome.standardError))")
    }
    return outcome.standardOutput
  }

  /// Copies the index with its access and modification times, as `cp -p` does, so that git judges
  /// the stat data of its entries as it does with the real index.
  private static func copyKeepingTimes(_ source: String, to destination: String) throws {
    var status = stat()
    guard stat(source, &status) == 0,
      copyfile(source, destination, nil, copyfile_flags_t(COPYFILE_DATA)) == 0
    else {
      throw ToolError(description: "cannot copy the index: \(String(cString: strerror(errno)))")
    }
    var times = [status.st_atimespec, status.st_mtimespec]
    guard utimensat(AT_FDCWD, destination, &times, 0) == 0 else {
      throw ToolError(
        description: "cannot set the times of the copy of the index: "
          + String(cString: strerror(errno)))
    }
  }
}

/// Condition 2: the first line of `xcodebuild -version` is `Xcode 27.` and a number. It runs as
/// git runs, through `/usr/bin/env` with the environment of the caller.
enum SelectedXcode {
  /// The reasons why the condition does not hold; none when it holds. Throws when `xcodebuild`
  /// cannot be run.
  static func reasons(in repository: GitRepository, scratch: String) throws -> [String] {
    let outcome = try ProcessRunner.run(
      "xcodebuild", ["-version"], in: repository.root,
      environment: ReleaseGuard.childEnvironment(repository.environment, scratch: scratch),
      standardErrorFile: scratch + "/xcodebuild-standard-error")
    // `env` exits with 127 when it finds no such program and with 126 when it cannot run it.
    if outcome.status == 126 || outcome.status == 127 {
      throw ToolError(
        description: "xcodebuild cannot be run (status \(outcome.status)): "
          + ReleaseGuard.firstLine(outcome.standardError))
    }
    if outcome.status != 0 {
      return ["xcodebuild -version exited with status \(outcome.status)"]
    }
    let line = ReleaseGuard.firstLine(outcome.standardOutput)
    if isXcode27(line) {
      return []
    }
    if line.isEmpty {
      return ["xcodebuild -version printed nothing"]
    }
    let shown = String(
      line.unicodeScalars.prefix(80).map { (0x20..<0x7F).contains($0.value) ? Character($0) : "?" }
    )
    return ["xcodebuild -version says \"\(shown)\""]
  }

  /// `Xcode 27.` and a number, which may have more numbers after dots: `Xcode 27.2`,
  /// `Xcode 27.0.1`.
  static func isXcode27(_ line: String) -> Bool {
    let prefix = "Xcode 27."
    guard line.hasPrefix(prefix) else {
      return false
    }
    let parts = line.dropFirst(prefix.count).split(
      separator: ".", omittingEmptySubsequences: false)
    return parts.allSatisfy { part in
      !part.isEmpty && part.utf8.allSatisfy { (0x30...0x39).contains($0) }
    }
  }
}

/// Condition 3: `Config/Local.xcconfig` in the root of the working tree gives each of the four
/// keys on exactly one plain line `KEY = value`, with a value that is not empty once the spaces
/// and tabs around it are cut. The delivery script reads the same lines, so a line that it could
/// read differently from Xcode fails: a condition in brackets, a reference `$(...)` or `${...}`,
/// a `//` comment after the value, a control character. Comment lines, empty lines and other
/// keys do not matter. The file is opened without following a symbolic link, which fails.
enum LocalSettings {
  struct Reading {
    /// Why the condition does not hold; empty when it holds. No reason holds a value.
    let reasons: [String]
    /// The values of the keys that are written right. Never printed.
    let values: [String: String]
  }

  static func load(root: String) -> Reading {
    let path = root + "/" + ReleaseGuard.settingsPath
    // O_NOFOLLOW: a symbolic link is refused and never followed, so a settings path that points
    // at the key file does not reach it. O_NONBLOCK: a pipe in the place of the file does not
    // make the run wait.
    let descriptor = open(path, O_RDONLY | O_NOFOLLOW | O_NONBLOCK | O_CLOEXEC)
    guard descriptor >= 0 else {
      if errno == ELOOP {
        return Reading(
          reasons: ["it is a symbolic link; put the file itself there"], values: [:])
      }
      if errno == ENOENT || errno == ENOTDIR {
        return Reading(
          reasons: [
            "the file does not exist; copy Config/Local.xcconfig.example to it and fill in the "
              + "four values"
          ], values: [:])
      }
      return Reading(
        reasons: ["the file cannot be read: \(String(cString: strerror(errno)))"], values: [:])
    }
    defer { close(descriptor) }
    var status = stat()
    guard fstat(descriptor, &status) == 0, status.st_mode & S_IFMT == S_IFREG else {
      return Reading(reasons: ["it is not a regular file"], values: [:])
    }
    var content: [UInt8] = []
    var chunk = [UInt8](repeating: 0, count: 64 * 1024)
    while true {
      let count = chunk.withUnsafeMutableBytes { read(descriptor, $0.baseAddress, $0.count) }
      if count < 0 {
        if errno == EINTR {
          continue
        }
        return Reading(
          reasons: ["the file cannot be read: \(String(cString: strerror(errno)))"], values: [:])
      }
      if count == 0 {
        break
      }
      content.append(contentsOf: chunk[0..<count])
    }
    return judge(content)
  }

  /// The lines of the file, judged key by key in the order of `ReleaseGuard.keys`.
  static func judge(_ content: [UInt8]) -> Reading {
    var found: [String: [[UInt8]]] = [:]
    for line in content.split(separator: UInt8(ascii: "\n"), omittingEmptySubsequences: false) {
      let text = Array(line.drop { isBlank($0) })
      if text.starts(with: Array("//".utf8)) {
        continue
      }
      for key in ReleaseGuard.keys where text.starts(with: Array(key.utf8)) {
        // The key ends where a blank, `=` or `[` follows it: `CLAM_TEAM_IDS` is another key.
        let after = Array(text.dropFirst(key.utf8.count))
        if let next = after.first, !isBlank(next), next != UInt8(ascii: "="),
          next != UInt8(ascii: "[")
        {
          continue
        }
        found[key, default: []].append(Array(line))
      }
    }

    var reasons: [String] = []
    var values: [String: String] = [:]
    for key in ReleaseGuard.keys {
      let lines = found[key] ?? []
      guard lines.count == 1, let line = lines.first else {
        reasons.append(
          lines.isEmpty ? "\(key) is missing" : "\(key) is written on \(lines.count) lines")
        continue
      }
      switch judge(line: line, key: key) {
      case .success(let value):
        values[key] = value
      case .failure(let reason):
        reasons.append(reason.description)
      }
    }
    return Reading(reasons: reasons, values: values)
  }

  /// The value of the one line of `key`, or why it is not a plain `KEY = value` with a value.
  private static func judge(line: [UInt8], key: String) -> Result<String, ToolError> {
    if line.contains(where: { ($0 < 0x20 && $0 != UInt8(ascii: "\t")) || $0 == 0x7F }) {
      return .failure(ToolError(description: "the line of \(key) holds a control character"))
    }
    let afterKey = line.drop { isBlank($0) }.dropFirst(key.utf8.count).drop { isBlank($0) }
    if afterKey.first == UInt8(ascii: "[") {
      return .failure(ToolError(description: "\(key) has a condition in brackets"))
    }
    guard afterKey.first == UInt8(ascii: "=") else {
      return .failure(ToolError(description: "\(key) is not written as KEY = value"))
    }
    var value = Array(afterKey.dropFirst().drop { isBlank($0) })
    while let last = value.last, isBlank(last) {
      value.removeLast()
    }
    let text = String(decoding: value, as: UTF8.self)
    if text.isEmpty {
      return .failure(ToolError(description: "\(key) has no value"))
    }
    if text.contains("$(") || text.contains("${") {
      return .failure(
        ToolError(description: "\(key) refers to another setting with $(...) or ${...}"))
    }
    if text.contains("//") {
      return .failure(ToolError(description: "\(key) has a // comment after its value"))
    }
    return .success(text)
  }

  private static func isBlank(_ byte: UInt8) -> Bool {
    byte == UInt8(ascii: " ") || byte == UInt8(ascii: "\t")
  }
}

/// Condition 4: `$HOME/.appstoreconnect/private_keys/AuthKey_<CLAM_ASC_KEY_ID>.p8` is a regular
/// file of the user, readable by its owner, with no permission for the group and for others. The
/// file is looked at with `lstat`, so a symbolic link fails, and it is never opened.
enum KeyFile {
  /// The reasons why the condition does not hold; none when it holds. `keyID` is nil when
  /// condition 3 gives no key id. No reason holds the key id.
  static func reasons(keyID: String?, home: String?) -> [String] {
    let shown = ReleaseGuard.keyFileShown
    guard let keyID else {
      return [
        "there is no key id, so no key file: \(ReleaseGuard.settingsPath) does not give "
          + ReleaseGuard.keyIDKey
      ]
    }
    guard !keyID.contains("/") else {
      return [
        "\(ReleaseGuard.keyIDKey) holds a slash, so it names no file in "
          + "~/.appstoreconnect/private_keys"
      ]
    }
    guard let home, !home.isEmpty else {
      return ["HOME is not set, so the key file \(shown) cannot be found"]
    }
    let path = home + "/.appstoreconnect/private_keys/AuthKey_" + keyID + ".p8"
    var status = stat()
    guard lstat(path, &status) == 0 else {
      if errno == ENOENT || errno == ENOTDIR {
        return ["the key file \(shown) does not exist"]
      }
      return ["the key file \(shown) cannot be looked at: \(String(cString: strerror(errno)))"]
    }
    switch status.st_mode & S_IFMT {
    case S_IFREG:
      break
    case S_IFLNK:
      return ["the key file \(shown) is a symbolic link; put the file itself there"]
    default:
      return ["the key file \(shown) is not a regular file"]
    }
    var reasons: [String] = []
    if status.st_uid != geteuid() {
      reasons.append("the key file \(shown) belongs to another user")
    }
    if status.st_mode & S_IRUSR == 0 {
      reasons.append("the key file \(shown) cannot be read by its owner")
    }
    if status.st_mode & S_IRWXG != 0 {
      reasons.append("the key file \(shown) gives permissions to its group (chmod 600)")
    }
    if status.st_mode & S_IRWXO != 0 {
      reasons.append("the key file \(shown) gives permissions to others (chmod 600)")
    }
    return reasons
  }
}
