#include <Arduino.h>
#include <ESP8266WiFi.h>
#include <ESP8266WebServer.h>
#include <ESP8266mDNS.h>
#include "wifi_secrets.h"

// ON/OFF name the power state at the NC outlet, not the relay coil.
constexpr uint8_t kRelayPin = 4;
constexpr uint8_t kOutletOnLevel = LOW;
constexpr uint8_t kOutletOffLevel = HIGH;
constexpr uint16_t kHttpPort = 8765;
constexpr size_t kMaxCommandLength = 24;

ESP8266WebServer server(kHttpPort);
bool outletOn = false;
bool wifiWasConnected = false;
bool mdnsStarted = false;
char command[kMaxCommandLength + 1];
size_t commandLength = 0;
bool commandOverflow = false;

void setOutlet(bool on) {
  digitalWrite(kRelayPin, on ? kOutletOnLevel : kOutletOffLevel);
  outletOn = on;
}

void reportSerialState() {
  Serial.println(outletOn ? "STATE ON" : "STATE OFF");
}

void reportWifi() {
  if (WiFi.status() == WL_CONNECTED) {
    Serial.print("WIFI ");
    Serial.println(WiFi.localIP());
  } else {
    Serial.println("WIFI DISCONNECTED");
  }
}

void handleSerialCommand() {
  if (commandOverflow) {
    Serial.println("ERR TOO_LONG");
  } else {
    command[commandLength] = '\0';
    if (strcmp(command, "ID") == 0) {
      Serial.println("ID GPIO4_RELAY_V2");
    } else if (strcmp(command, "STATUS") == 0) {
      reportSerialState();
    } else if (strcmp(command, "WIFI") == 0) {
      reportWifi();
    } else if (strcmp(command, "ON") == 0) {
      setOutlet(true);
      reportSerialState();
    } else if (strcmp(command, "OFF") == 0) {
      setOutlet(false);
      reportSerialState();
    } else if (commandLength != 0) {
      Serial.println("ERR COMMAND");
    }
  }
  commandLength = 0;
  commandOverflow = false;
}

bool authorized() {
  const String supplied = server.header("X-Relay-Key");
  const size_t expectedLength = strlen(RELAY_HTTP_KEY);
  if (supplied.length() != expectedLength) return false;
  uint8_t difference = 0;
  for (size_t i = 0; i < expectedLength; ++i) {
    difference |= static_cast<uint8_t>(supplied[i] ^ RELAY_HTTP_KEY[i]);
  }
  return difference == 0;
}

void sendState() {
  String body = F("{\"id\":\"gpio4-relay-v2\",\"state\":\"");
  body += outletOn ? F("on") : F("off");
  body += F("\",\"gpio4\":");
  body += outletOn ? '0' : '1';
  body += F("}");
  server.send(200, "application/json", body);
}

void handleStatus() {
  if (!authorized()) {
    server.send(401, "application/json", "{\"error\":\"unauthorized\"}");
    return;
  }
  sendState();
}

void handleOn() {
  if (!authorized()) {
    server.send(401, "application/json", "{\"error\":\"unauthorized\"}");
    return;
  }
  setOutlet(true);
  sendState();
}

void handleOff() {
  if (!authorized()) {
    server.send(401, "application/json", "{\"error\":\"unauthorized\"}");
    return;
  }
  setOutlet(false);
  sendState();
}

void setup() {
  // Preload OFF before GPIO4 becomes an output. NC wiring can still supply
  // power while the ESP8266 is unpowered or before this code runs.
  digitalWrite(kRelayPin, kOutletOffLevel);
  pinMode(kRelayPin, OUTPUT);
  outletOn = false;

  Serial.begin(115200);
  Serial.println("READY GPIO4_RELAY_V2");
  reportSerialState();

  server.collectHeaders("X-Relay-Key");
  server.on("/api/v1/status", HTTP_GET, handleStatus);
  server.on("/api/v1/on", HTTP_POST, handleOn);
  server.on("/api/v1/off", HTTP_POST, handleOff);
  server.onNotFound([]() {
    server.send(404, "application/json", "{\"error\":\"not_found\"}");
  });

  WiFi.persistent(false);
  WiFi.mode(WIFI_STA);
  WiFi.hostname("gpio4-relay");
  WiFi.setAutoReconnect(true);
  WiFi.begin(RELAY_WIFI_SSID, RELAY_WIFI_PASSWORD);
}

void loop() {
  while (Serial.available()) {
    const char c = static_cast<char>(Serial.read());
    if (c == '\n') {
      handleSerialCommand();
    } else if (c != '\r' && !commandOverflow) {
      if (commandLength < kMaxCommandLength) {
        command[commandLength++] = c;
      } else {
        commandOverflow = true;
      }
    }
  }

  const bool connected = WiFi.status() == WL_CONNECTED;
  if (connected && !wifiWasConnected) {
    server.begin();
    mdnsStarted = MDNS.begin("gpio4-relay");
    if (mdnsStarted) MDNS.addService("http", "tcp", kHttpPort);
    reportWifi();
  }
  if (!connected) mdnsStarted = false;
  wifiWasConnected = connected;
  if (connected) {
    server.handleClient();
    if (mdnsStarted) MDNS.update();
  }
  delay(1);
}
