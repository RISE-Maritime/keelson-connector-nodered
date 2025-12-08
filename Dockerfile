# Use the official Node-RED base image
FROM nodered/node-red:latest

# Install Zenoh nodes for Node-RED (WebSocket connectivity to Zenoh router)
RUN npm install @freol35241/nodered-contrib-zenoh

# Install Keelson JS SDK with Node-RED nodes for envelope/payload handling
RUN npm install @rise-maritime/keelson-js