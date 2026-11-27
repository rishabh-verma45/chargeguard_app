# ⚡ ChargeGuard — Smart EV Battery Charging & Health Monitoring System

**ChargeGuard** is a hybrid embedded IoT electric vehicle (EV) charging station and battery telemetry platform. It combines an **ARM7TDMI-S (LPC2148)** master safety controller with an **ESP8266 (NodeMCU)** cloud bridge to deliver real-time power monitoring, RFID user authentication, on-card offline wallet transactions, and live Firebase cloud synchronization.

---

## 🏗️ System Architecture

The system splits deterministic real-time hardware safety from asynchronous cloud networking across a dual-controller architecture communicating over a **9600 Baud UART1** serial crossover bridge:

```text
[ MIFARE 1K RFID ] ──(SPI0)──> [ LPC2148 Master Controller ] <──(UART1 @ 9600)──> [ NodeMCU ESP8266 ]
[ ACS712 Current ] ──(ADC)───>   • Deterministic Safety Cutoff                         │
[ Voltage Divider] ──(ADC)───>   • Coulomb Counting & SoC Model                    (Wi-Fi / HTTPS)
[ DHT11 Temp/Hum ] ──(GPIO)──>   • On-Card Sector 1 EEPROM Read/Write                  │
[ IRFZ44N MOSFET ] <─(GPIO)──    • 16x2 Parallel LCD & Buzzer UI                       ▼
                                                                             [ Firebase Realtime DB ]
                                                                                       │
                                                                                       ▼
                                                                             [ Flutter Mobile App ]
```

---

## ✨ Key Features

* **Deterministic Hardware Protection:** Hardware-level overcurrent (`> 3.0A`) and over-temperature (`> 45°C`) protection circuits immediately isolate the **IRFZ44N MOSFET** charger switch and bill delivered energy up to the trip point.
* **Hybrid State of Charge (SoC) & Health Engine:** Combines an open-circuit resting Li-ion voltage lookup table at session start with real-time **Coulomb counting integration** ($\text{mAh}$) during active charging, alongside a cycle-and-thermal moving-average health estimator.
* **Dual-Ledger RFID Wallet (MIFARE Classic 1K):** Uses the **MFRC522** over SPI0 to authenticate Sector 1 and store user wallet balances (Block 5) and last session logs (Block 6) directly on the card's EEPROM alongside Firebase RTDB synchronization.
* **Idempotent Cloud Billing:** Every payment packet (`PAY:<UID>,<AMOUNT>,<SEQ>`) carries a unique sequence number so serial retries after network timeouts never double-deduct a user's wallet.
* **Static Offline Fallback Cache:** An open-addressed hash table (zero dynamic heap/malloc) caches recently authenticated users locally to permit capped offline charging credit if Wi-Fi drops.
* **Watchdog Failsafe:** Hardware Watchdog Timer (`WDT`) automatically resets the system and pulls the MOSFET gate LOW if firmware execution hangs.

---

## 🛠️ Hardware Components

| Component | Role / Specification |
| :--- | :--- |
| **NXP LPC2148** | ARM7TDMI-S Master Controller (`12 MHz` crystal, `60 MHz` CCLK/PCLK) |
| **NodeMCU ESP8266** | Wi-Fi Cloud Bridge & Firebase RTDB Telemetry Client |
| **MFRC522 RFID Module** | `13.56 MHz` SPI RFID Reader/Writer (`3.3V` logic) |
| **ACS712 (5A)** | Hall-Effect Current Sensor (`185 mV/A` sensitivity) |
| **TP4056 + IRFZ44N** | Li-Ion Charger Module switched via N-Channel Power MOSFET |
| **DHT11 Sensor** | Ambient/Battery Temperature & Humidity Sensor |
| **16x2 Character LCD** | HD44780 4-Bit Parallel Local Status Display |

---

## 🔌 Master Pinout & Wiring Map

### 1. LPC2148 $\leftrightarrow$ NodeMCU ESP8266 (UART1 Crossover)
| LPC2148 Pin | NodeMCU Pin | Signal | Notes |
| :--- | :--- | :--- | :--- |
| `P0.8` (`TXD1`) | `RX` (`GPIO3`) | Serial TX $\rightarrow$ RX | `9600 Baud`, 8N1 |
| `P0.9` (`RXD1`) | `TX` (`GPIO1`) | Serial RX $\leftarrow$ TX | `9600 Baud`, 8N1 |
| `GND` | `GND` | Common Ground | **Mandatory direct master ground link** |

### 2. LPC2148 $\leftrightarrow$ MFRC522 RFID Reader (SPI0)
| LPC2148 Pin | RC522 Pin | Function |
| :--- | :--- | :--- |
| `P0.4` (`SCK0`) | `SCK` | SPI Clock |
| `P0.5` (`MISO0`) | `MISO` | Master In Slave Out |
| `P0.6` (`MOSI0`) | `MOSI` | Master Out Slave In |
| `P0.20` (`GPIO`) | `SDA / CS` | Software Chip Select |
| `P0.21` (`GPIO`) | `RST` | Hardware Reset |
| `3.3V` Rail | `3.3V` | **Strictly 3.3V (Do not connect to 5V)** |

### 3. Sensors, Charger Switch & Local UI
| Peripheral | LPC2148 Pin | Circuit Details |
| :--- | :--- | :--- |
| **ACS712 Current** | `P0.29` (`AD0.2`) | Connected via $22\text{ k}\Omega / 47\text{ k}\Omega$ voltage divider |
| **Battery Voltage** | `P0.30` (`AD0.3`) | Connected via $10\text{ k}\Omega / 22\text{ k}\Omega$ voltage divider |
| **IRFZ44N MOSFET** | `P0.17` (`GPIO`) | Gate via $220\ \Omega$ series resistor + $10\text{ k}\Omega$ pull-down to GND |
| **DHT11 Sensor** | `P0.16` (`GPIO`) | Powered from `3.3V` rail, timed via `Timer1` (`1 MHz`) |
| **16x2 LCD Data** | `P0.10`–`P0.13` | `D4`–`D7` (4-bit mode) |
| **16x2 LCD Control**| `P1.24`, `P1.23`, `P1.22` | `RS`, `RW`, `EN` |
| **Buzzer** | `P0.7` (`GPIO`) | Audible tap & fault alarm |

---

## 📂 Repository Structure

```text
ChargeGuard/
├── Firmware_LPC2148/
│   └── main.c                  # ARM7 C90 master firmware (Keil uVision)
├── Firmware_ESP8266/
│   └── nodemcu_bridge.ino      # ESP8266 Wi-Fi & Firebase RTDB bridge (Arduino IDE)
├── Tools_ESP32_Programmer/
│   └── ESP32_RFID_Writer.ino   # Standalone MIFARE 1K Sector 1 card formatter
└── README.md
```

---

## 🚀 Setup & Deployment

### 1. Format MIFARE 1K RFID Cards (Optional)
1. Open `ESP32_RFID_Writer.ino` in the **Arduino IDE** and select **ESP32 Dev Module**.
2. Flash the sketch, open the Serial Monitor at `115200 Baud`, and tap a blank MIFARE 1K card to initialize **Block 5** (`₹200.00` wallet balance) and **Block 6** (`0.00 kWh` / `₹0.00` session history).

### 2. Flash the NodeMCU ESP8266 Bridge
1. In the Arduino IDE, install the **ESP8266 Board Package** and the **`FirebaseESP8266`** library.
2. Open `nodemcu_bridge.ino` and update your credentials:
   ```cpp
   #define WIFI_SSID "YOUR_WIFI_NAME"
   #define WIFI_PASSWORD "YOUR_WIFI_PASSWORD"
   #define FIREBASE_HOST "your-project-id-default-rtdb.firebaseio.com"
   #define FIREBASE_AUTH "YOUR_WEB_API_KEY_OR_DATABASE_SECRET"
   ```
3. Select **NodeMCU 1.0 (ESP-12E Module)** and upload at `115200 Baud` (the runtime UART bridge operates at `9600 Baud`).

### 3. Compile & Flash the LPC2148 Controller
1. Open `main.c` in **Keil uVision** targeting **NXP LPC2148**.
2. Ensure **C90** mode is active (all variable declarations are placed at the top of their respective blocks).
3. Build the `.hex` target (`F7`) and flash it to the LPC2148 board using **Flash Magic** (`12.000 MHz` crystal frequency).

---

## 📡 Serial Protocol Specification (`9600 Baud`)

| Direction | Packet Format | Description |
| :--- | :--- | :--- |
| **LPC $\rightarrow$ ESP** | `AUTH:<UID>\n` | Requests user validation and wallet balance lookup. |
| **ESP $\rightarrow$ LPC** | `AUTH_OK,<UID>,<Name>,<Wallet>,<BattID>,<Valid>\n` | Confirms user status and initializes session parameters. |
| **LPC $\rightarrow$ ESP** | `DATA:<UID>,<BattID>,<V>,<I>,<T>,<H>,<SoC>,<Health>,<mAh>,<Wallet>,<Status>\n` | Streams live telemetry every `2000 ms` during active charging. |
| **LPC $\rightarrow$ ESP** | `PAY:<UID>,<Amount>,<Seq>\n` | Submits final session cost with an idempotent sequence ID. |
| **ESP $\rightarrow$ LPC** | `PAY_OK,<NewWallet>,1\n` | Confirms database deduction and resets station to `IDLE`. |

---

## 🛡️ License

This project is open-source and available under the [MIT License](LICENSE).
