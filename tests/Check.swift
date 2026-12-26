import Foundation

func verify(_ condition: Bool, file: String = #fileID, line: Int = #line) {
  if !condition {
    print("Verification failed in", file, "at", line)
    fflush(stdout)
    exit(1)
  }
}
