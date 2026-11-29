/// The table of `tracked-files` in the spec of E-03: the paths that must not be in git. This is
/// the one place that holds it. Both parts of the check, the tests and the `.gitignore` of the
/// repository read it from here; a later spec that needs a larger file or another forbidden
/// name changes this table, the tool and `.gitignore` in one commit.
struct ForbiddenFile: Sendable {
  enum Group: CaseIterable, Sendable {
    case signingMaterial
    case localConfiguration
    case tdlibData
    case buildOutput
    case leftovers

    /// The comment line of the group in `.gitignore`.
    var title: String {
      switch self {
      case .signingMaterial: "Signing material"
      case .localConfiguration: "Local configuration"
      case .tdlibData: "TDLib data"
      case .buildOutput: "Build output"
      case .leftovers: "Editor and system leftovers"
      }
    }
  }

  let group: Group
  /// A line of a `.gitignore` in the root, so `#*#` is written with a backslash.
  let pattern: String
  /// A path that the pattern matches, for part 2 of the check and for the tests.
  let sample: String
  /// A name that the pattern does not forbid although it matches: `.gitignore` re-includes it
  /// with a line that starts with `!`.
  let exception: String?

  private let matcher: GitIgnorePattern
  private let exceptionMatcher: GitIgnorePattern?

  init(_ group: Group, _ pattern: String, sample: String, except exception: String? = nil) {
    self.group = group
    self.pattern = pattern
    self.sample = sample
    self.exception = exception
    matcher = GitIgnorePattern(pattern)
    exceptionMatcher = exception.map(GitIgnorePattern.init)
  }

  func matches(path: String) -> Bool {
    matcher.matches(path: path) && !(exceptionMatcher?.matches(path: path) ?? false)
  }
}

enum ForbiddenFiles {
  /// A file larger than this many bytes (1 MiB) fails; a file of exactly this size passes.
  static let sizeLimit: Int64 = 1_048_576

  static let table: [ForbiddenFile] = [
    ForbiddenFile(.signingMaterial, "*.p12", sample: "sample.p12"),
    ForbiddenFile(.signingMaterial, "*.p8", sample: "sample.p8"),
    ForbiddenFile(.signingMaterial, "*.cer", sample: "sample.cer"),
    ForbiddenFile(.signingMaterial, "*.pem", sample: "sample.pem"),
    ForbiddenFile(.signingMaterial, "*.key", sample: "sample.key"),
    ForbiddenFile(.signingMaterial, "*.mobileprovision", sample: "sample.mobileprovision"),
    ForbiddenFile(.signingMaterial, "*.provisionprofile", sample: "sample.provisionprofile"),
    ForbiddenFile(.signingMaterial, "*.certSigningRequest", sample: "sample.certSigningRequest"),

    ForbiddenFile(.localConfiguration, "Config/Local.xcconfig", sample: "Config/Local.xcconfig"),
    ForbiddenFile(.localConfiguration, ".env", sample: ".env"),
    ForbiddenFile(.localConfiguration, ".env.*", sample: ".env.local", except: ".env.example"),
    ForbiddenFile(.localConfiguration, "secrets/", sample: "secrets/sample.txt"),
    ForbiddenFile(
      .localConfiguration, ".claude/settings.local.json", sample: ".claude/settings.local.json"),

    ForbiddenFile(.tdlibData, "tdlib/", sample: "tdlib/sample.txt"),
    ForbiddenFile(.tdlibData, "tdlib-db/", sample: "tdlib-db/sample.txt"),
    ForbiddenFile(.tdlibData, "*.tdlib", sample: "sample.tdlib"),
    ForbiddenFile(.tdlibData, "*.db", sample: "sample.db"),
    ForbiddenFile(.tdlibData, "*.db-journal", sample: "sample.db-journal"),
    ForbiddenFile(.tdlibData, "*.binlog", sample: "sample.binlog"),

    ForbiddenFile(.buildOutput, "DerivedData/", sample: "DerivedData/sample.txt"),
    ForbiddenFile(.buildOutput, ".build/", sample: ".build/sample.txt"),
    ForbiddenFile(.buildOutput, ".swiftpm/", sample: ".swiftpm/sample.txt"),
    ForbiddenFile(.buildOutput, "xcuserdata/", sample: "xcuserdata/sample.txt"),
    ForbiddenFile(.buildOutput, "*.xcresult", sample: "sample.xcresult"),
    ForbiddenFile(.buildOutput, "*.xcarchive", sample: "sample.xcarchive"),
    ForbiddenFile(.buildOutput, "*.ipa", sample: "sample.ipa"),

    ForbiddenFile(.leftovers, "*~", sample: "sample.txt~"),
    ForbiddenFile(.leftovers, "\\#*#", sample: "#sample#"),
    ForbiddenFile(.leftovers, ".#*", sample: ".#sample"),
    ForbiddenFile(.leftovers, "*.swp", sample: "sample.swp"),
    ForbiddenFile(.leftovers, "*.orig", sample: "sample.orig"),
    ForbiddenFile(.leftovers, "*.rej", sample: "sample.rej"),
    ForbiddenFile(.leftovers, ".DS_Store", sample: ".DS_Store"),
  ]

  /// The lines of `.gitignore` that the table asks for, in order: for every row its pattern and,
  /// when the row has an exception, the line that re-includes it. Comment lines are not here.
  static var gitignoreLines: [String] {
    table.flatMap { entry in
      [entry.pattern] + (entry.exception.map { ["!" + $0] } ?? [])
    }
  }
}
