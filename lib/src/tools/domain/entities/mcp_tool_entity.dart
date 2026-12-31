/// Entity representing a tool exposed by an MCP (Model Context Protocol) server.
class McpToolEntity {
  final String serverName;
  final String name;
  final String? description;
  final Map<String, dynamic> inputSchema;

  /// The server's hints: changes nothing / may destroy.
  final bool readOnly;
  final bool destructive;

  const McpToolEntity({
    required this.serverName,
    required this.name,
    this.description,
    this.inputSchema = const {},
    this.readOnly = false,
    this.destructive = false,
  });
}
