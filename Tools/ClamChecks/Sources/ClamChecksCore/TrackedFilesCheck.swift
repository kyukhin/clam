/// The check `tracked-files`: the paths that must not be in git, in two parts (spec of E-03).
///
/// 1. No path of the checked set matches a pattern of the table, and no file is larger than
///    1 MiB. A symbolic link is checked by its name only, a binary file by its name and size.
/// 2. The `.gitignore` in the root of the repository ignores a sample of every pattern, so that
///    a line removed from it fails before any such file appears.
struct TrackedFilesCheck: RepositoryCheck {
  let name = "tracked-files"

  func violations(in file: CheckedFile) throws -> [Violation] {
    var found: [Violation] = []
    for entry in ForbiddenFiles.table where entry.matches(path: file.path) {
      found.append(
        Violation(
          path: file.path, position: nil, check: name,
          message: "matches the pattern \(entry.pattern) (\(entry.group.title))"))
    }
    if case .regular(let size) = file.kind, size > ForbiddenFiles.sizeLimit {
      found.append(
        Violation(
          path: file.path, position: nil, check: name,
          message: "larger than 1 MiB (\(size) bytes)"))
    }
    return found
  }

  func violations(in repository: GitRepository) throws -> [Violation] {
    let decisions = try repository.ignoreDecisions(for: ForbiddenFiles.table.map(\.sample))
    return ForbiddenFiles.table.compactMap { entry in
      if decisions[entry.sample]?.isIgnoredByRootFile == true {
        return nil
      }
      return Violation(
        path: ".gitignore", position: nil, check: name,
        message: "does not ignore \(entry.sample), a sample of the pattern \(entry.pattern)")
    }
  }
}
