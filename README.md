# Keelson Connector for Node-RED

A Docker Compose setup for integrating Node-RED with Keelson via Zenoh, providing full envelope and protobuf payload handling.

## Overview

This project provides a ready-to-use environment that combines:

- **Zenoh Router** - Running with the Remote API plugin for WebSocket connectivity
- **Node-RED** - Visual flow programming with Zenoh and Keelson nodes
- **[@freol35241/nodered-contrib-zenoh](https://www.npmjs.com/package/@freol35241/nodered-contrib-zenoh)** - Node-RED nodes for Zenoh pub/sub communication
- **[@rise-maritime/keelson-js](https://www.npmjs.com/package/@rise-maritime/keelson-js)** - Keelson SDK with Node-RED nodes for envelope and protobuf payload handling

## Architecture

```
┌─────────────────┐         ┌──────────────────┐         ┌─────────────────────────────────┐
│   Zenoh         │◄───────►│  Zenoh Router    │◄───────►│  Node-RED                       │
│   Network       │         │  + Remote API    │   WS    │  + Zenoh Nodes                  │
│   (Peers)       │         │  (Port 10000)    │         │  + Keelson Envelope/Payload     │
└─────────────────┘         └──────────────────┘         └─────────────────────────────────┘
```

## Available Node-RED Nodes

### Zenoh Nodes (from @freol35241/nodered-contrib-zenoh)

| Node | Description |
|------|-------------|
| **zenoh-config** | Configuration node for Zenoh WebSocket connection |
| **zenoh-subscribe** | Subscribe to Zenoh key expressions with wildcard support |
| **zenoh-put** | Publish data to Zenoh key expressions |
| **zenoh-query** | Send queries to Zenoh queryables |
| **zenoh-queryable** | Respond to incoming Zenoh queries |

### Keelson Nodes (from @rise-maritime/keelson-js)

| Node | Description |
|------|-------------|
| **keelson-enclose** | Wrap payload bytes with Keelson envelope (adds timestamps) |
| **keelson-uncover** | Extract payload and timestamps from Keelson envelope |
| **keelson-encode-payload** | Convert JavaScript objects to protobuf format |
| **keelson-decode-payload** | Convert protobuf payloads to JavaScript objects |

## Quick Start

### Prerequisites

- Docker
- Docker Compose

### Launch the Environment

```bash
# Clone the repository
git clone <repository-url>
cd keelson-connector-nodered

# Start all services
docker-compose up -d

# View logs
docker-compose logs -f
```

### Access Node-RED

Open your browser and navigate to: **http://localhost:1880**

### Stop the Environment

```bash
docker-compose down

# To also remove volumes
docker-compose down -v
```

## Example Flows

### Receiving Keelson Messages

```
[zenoh-subscribe] → [keelson-uncover] → [keelson-decode-payload] → [debug]
```

1. **zenoh-subscribe**: Subscribes to `keelson/v0/**` to receive all Keelson messages
2. **keelson-uncover**: Extracts the payload and timestamps from the Keelson envelope
3. **keelson-decode-payload**: Decodes the protobuf payload to a JavaScript object
4. **debug**: Displays the decoded message

### Sending Keelson Messages

```
[inject] → [keelson-encode-payload] → [keelson-enclose] → [zenoh-put]
```

1. **inject**: Creates a JavaScript object payload (e.g., `{latitude: 57.7089, longitude: 11.9746}`)
2. **keelson-encode-payload**: Encodes the payload to protobuf format based on the topic subject
3. **keelson-enclose**: Wraps the payload in a Keelson envelope with timestamps
4. **zenoh-put**: Publishes the message to Zenoh

### Import Example Flow

An example flow is included in `flows/example_keelson_flow.json`. To import it:

1. Open Node-RED (http://localhost:1880)
2. Click the menu (☰) → Import
3. Select "Clipboard" or paste the JSON from the example file
4. Deploy the flow

## Keelson Topic Convention

Keelson topics follow this structure:

```
keelson/{version}/{realm}/{entity_id}/pubsub/{subject}/{source_id}
```

**Components:**

| Part | Description | Example |
|------|-------------|---------|
| `version` | Protocol version | `v0` |
| `realm` | Deployment realm | `my_realm` |
| `entity_id` | Vessel or entity identifier | `my_vessel` |
| `pubsub` | Category (always `pubsub` for data streams) | `pubsub` |
| `subject` | Data type (180+ available) | `location_fix`, `heading_true_north_deg` |
| `source_id` | Sensor/source identifier | `gps`, `compass` |

**Example topics:**

- `keelson/v0/realm/vessel_1/pubsub/location_fix/gps`
- `keelson/v0/realm/vessel_1/pubsub/heading_true_north_deg/compass`
- `keelson/v0/realm/station/pubsub/raw_image/camera/rgb/0`

**Wildcard subscriptions:**

- `keelson/v0/**` - All Keelson messages
- `keelson/v0/realm/vessel_1/**` - All messages from vessel_1
- `keelson/v0/+/+/pubsub/location_fix/+` - All location fixes

## Configuration

### Zenoh Router

The Zenoh router is configured with:

| Setting | Value | Description |
|---------|-------|-------------|
| Image | `eclipse/zenoh:1.6.2` | Official Zenoh Docker image |
| Mode | `peer` | Allows peer-to-peer connections |
| WebSocket Port | `10000` | Remote API plugin endpoint |
| Network Mode | `host` | For local network peer discovery |

### Node-RED

| Setting | Value | Description |
|---------|-------|-------------|
| Base Image | `nodered/node-red:latest` | Official Node-RED image |
| NODE_OPTIONS | `--experimental-wasm-modules` | Required for Zenoh WASM |
| Network Mode | `host` | Connects to Zenoh on localhost |

### Zenoh Session Configuration

When configuring Zenoh nodes in Node-RED, use:

- **WebSocket URL**: `ws://localhost:10000`

## Payload Handling

All Zenoh nodes transport data as raw Node.js Buffers. The Keelson nodes handle the conversion between:

- **JavaScript Objects** ↔ **Protobuf Format** (keelson-encode-payload / keelson-decode-payload)
- **Payload Bytes** ↔ **Keelson Envelope** (keelson-enclose / keelson-uncover)

### Processing Raw Buffers

If you need to process raw buffers without Keelson encoding:

```javascript
// In a function node - convert buffer to string
msg.payload = msg.payload.toString('utf8');
return msg;

// Convert to JSON object
msg.payload = JSON.parse(msg.payload.toString('utf8'));
return msg;

// Create buffer from string for publishing
msg.payload = Buffer.from(JSON.stringify(myObject));
return msg;
```

## Development

### Rebuilding After Changes

```bash
docker-compose down
docker-compose up -d --build
```

### Viewing Logs

```bash
# All services
docker-compose logs -f

# Specific service
docker-compose logs -f node-red
docker-compose logs -f zenoh-router
```

### Persistent Data

Node-RED flows are persisted in the `node-red-data` Docker volume. To backup:

```bash
docker cp node-red:/data ./backup
```

## Troubleshooting

### Zenoh Connection Issues

1. Verify the Zenoh router is running: `docker-compose logs zenoh-router`
2. Check the WebSocket endpoint is accessible: `curl -I http://localhost:10000`
3. Ensure the Zenoh config node uses `ws://localhost:10000`

### WASM Errors

Ensure `NODE_OPTIONS=--experimental-wasm-modules --no-warnings` is set in the Node-RED container environment.

### Missing Keelson Nodes

If Keelson nodes don't appear in the Node-RED palette:

1. Rebuild the container: `docker-compose up -d --build`
2. Check the build logs for npm install errors

## References

- [nodered-contrib-zenoh](https://www.npmjs.com/package/@freol35241/nodered-contrib-zenoh) - Zenoh nodes for Node-RED
- [@rise-maritime/keelson-js](https://www.npmjs.com/package/@rise-maritime/keelson-js) - Keelson JavaScript SDK
- [Keelson Protocol](https://github.com/RISE-Maritime/keelson) - Maritime data protocol
- [Zenoh](https://zenoh.io/) - Zero Overhead Network Protocol
- [Zenoh Remote API Plugin](https://github.com/ZettaScaleLabs/zenoh-ts) - WebSocket interface for Zenoh
- [Node-RED Documentation](https://nodered.org/docs/)

## License

Apache-2.0. See LICENSE file for details.

## Contributing

Contributions are welcome! Please feel free to submit issues or pull requests.
