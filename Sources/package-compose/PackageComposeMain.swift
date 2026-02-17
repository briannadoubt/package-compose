import Foundation

@main
struct PackageComposeMain {
    static func main() {
        do {
            let command = try CLICommand.parse(arguments: CommandLine.arguments)
            try command.run()
        } catch {
            fputs("error: \(error.localizedDescription)\n", stderr)
            exit(1)
        }
    }
}
