import Foundation

struct ToolError: Error, CustomStringConvertible {
  let description: String
}

/// The repository that holds a directory, and the set of files a commit of its working tree
/// would hold. git decides what is in the set: this type never walks directories and never
/// reads an ignore file itself.
struct GitRepository {
  /// The root of the working tree.
  let root: String
  let environment: [String: String]

  static func locate(from directory: String, environment: [String: String]) throws
    -> GitRepository
  {
    let result = try runGit(
      ["rev-parse", "--show-toplevel"], in: directory, environment: environment)
    guard result.status == 0 else {
      throw ToolError(description: "\(directory): not inside a git working tree")
    }
    var output = result.standardOutput
    if output.last == UInt8(ascii: "\n") {
      output.removeLast()
    }
    let root = String(decoding: output, as: UTF8.self)
    guard !root.isEmpty else {
      throw ToolError(description: "\(directory): git did not name the root of the repository")
    }
    return GitRepository(root: root, environment: environment)
  }

  /// Every tracked path and every untracked path that git does not ignore, relative to the
  /// root, as the raw bytes git stores. A tracked path that is deleted on disk is still here.
  func listPaths() throws -> [[UInt8]] {
    let result = try Self.runGit(
      ["ls-files", "-z", "--cached", "--others", "--exclude-standard", "--deduplicate"],
      in: root, environment: environment)
    guard result.status == 0 else {
      throw ToolError(description: "git ls-files failed with status \(result.status)")
    }
    return result.standardOutput
      .split(separator: 0, omittingEmptySubsequences: true)
      .map { Array($0) }
  }

  /// What git says about one path when only the files of the repository are asked.
  struct IgnoreDecision: Equatable {
    /// The file that holds the winning pattern, as git prints it (`.gitignore` for the one in
    /// the root, `.git/info/exclude`, a path below the root, the global excludes file), or nil
    /// when no pattern matches.
    let source: String?
    /// The winning line; a line that starts with `!` re-includes the path.
    let pattern: String?

    /// True when the `.gitignore` in the root ignores the path: no other file counts.
    var isIgnoredByRootFile: Bool {
      source == ".gitignore" && pattern.map { !$0.hasPrefix("!") } == true
    }
  }

  /// Asks `git check-ignore` about paths that need not exist, as if none were tracked, and with
  /// `core.ignorecase` off so that the answer is the same on every machine. The paths must not
  /// hold a character that git quotes.
  func ignoreDecisions(for paths: [String]) throws -> [String: IgnoreDecision] {
    let result = try Self.runGit(
      [
        "-c", "core.ignorecase=false", "check-ignore", "--verbose", "--non-matching",
        "--no-index", "--",
      ] + paths,
      in: root, environment: environment)
    guard result.status == 0 || result.status == 1 else {
      throw ToolError(description: "git check-ignore failed with status \(result.status)")
    }
    var decisions: [String: IgnoreDecision] = [:]
    for line in String(decoding: result.standardOutput, as: UTF8.self).split(separator: "\n") {
      let halves = line.split(separator: "\t", maxSplits: 1, omittingEmptySubsequences: false)
      guard halves.count == 2 else {
        continue
      }
      let fields = halves[0].split(separator: ":", maxSplits: 2, omittingEmptySubsequences: false)
      guard fields.count == 3 else {
        continue
      }
      decisions[String(halves[1])] =
        fields[0].isEmpty
        ? IgnoreDecision(source: nil, pattern: nil)
        : IgnoreDecision(source: String(fields[0]), pattern: String(fields[2]))
    }
    return decisions
  }

  private static func runGit(
    _ arguments: [String], in directory: String, environment: [String: String]
  ) throws -> ProcessOutcome {
    try ProcessRunner.run("git", arguments, in: directory, environment: environment)
  }
}

/// What a finished process left: its exit status and what it wrote.
struct ProcessOutcome {
  let status: Int32
  let standardOutput: [UInt8]
  /// Empty unless the caller asked for it.
  let standardError: [UInt8]
}

/// Runs a program through `/usr/bin/env` with the environment of the caller, the way the tool
/// runs git and `swift package`. Standard input is empty.
enum ProcessRunner {
  /// Standard error is dropped, unless `standardErrorFile` names a file that the caller may
  /// create and remove: the program writes there, and the content is returned. A file, and not a
  /// second pipe, so that no thread has to wait for a reader of it.
  static func run(
    _ tool: String, _ arguments: [String], in directory: String, environment: [String: String],
    standardErrorFile: String? = nil
  ) throws -> ProcessOutcome {
    let process = Process()
    process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
    process.arguments = [tool] + arguments
    process.currentDirectoryURL = URL(fileURLWithPath: directory)
    process.environment = environment
    let pipe = Pipe()
    process.standardOutput = pipe
    process.standardInput = FileHandle.nullDevice
    var errorHandle: FileHandle?
    if let standardErrorFile {
      guard FileManager.default.createFile(atPath: standardErrorFile, contents: nil),
        let handle = FileHandle(forWritingAtPath: standardErrorFile)
      else {
        throw ToolError(description: "cannot make the file \(standardErrorFile)")
      }
      errorHandle = handle
      process.standardError = handle
    } else {
      process.standardError = FileHandle.nullDevice
    }
    defer {
      try? errorHandle?.close()
    }
    do {
      try process.run()
    } catch {
      throw ToolError(description: "cannot run \(tool): \(error.localizedDescription)")
    }
    let data = pipe.fileHandleForReading.readDataToEndOfFile()
    process.waitUntilExit()
    var errorData = Data()
    if let standardErrorFile {
      errorData = (try? Data(contentsOf: URL(fileURLWithPath: standardErrorFile))) ?? Data()
      try? FileManager.default.removeItem(atPath: standardErrorFile)
    }
    return ProcessOutcome(
      status: process.terminationStatus, standardOutput: Array(data),
      standardError: Array(errorData))
  }
}
