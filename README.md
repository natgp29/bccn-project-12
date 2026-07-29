# Self-Healing Network Monitor

A Python-based network monitoring and automated recovery system developed as part of the **Basic Concepts in Computer Networks (BCCN)** course.

The application continuously monitors network devices, detects connectivity failures, attempts automatic recovery using SSH, logs all events, and provides a simple web dashboard for monitoring device status.

---

## Features

- 📡 Real-time network device monitoring
- 🔍 Automatic failure detection using ICMP ping
- 🔄 SSH-based recovery attempts
- 📊 Flask web dashboard
- 📝 CSV event logging
- ⚙️ Configurable monitoring intervals and thresholds
- 💻 Windows-compatible implementation

---

## Tech Stack

- Python 3.x
- Flask
- Paramiko
- Ping3
- Pandas
- Psutil
- WinRM
- HTML/CSS

---

## Project Structure

```
bccn-project-12/
│
├── dashboard.py          # Flask dashboard
├── healer.py             # SSH recovery module
├── monitor.py            # Network monitoring
├── main.py               # Application entry point
├── config.json           # Device configuration
├── requirements.txt
├── logs/
│   └── events.csv
└── README.md
```

---

## How It Works

1. Reads monitored devices from `config.json`.
2. Periodically sends ICMP ping requests.
3. Detects unreachable devices.
4. Logs failure events.
5. Attempts automatic SSH recovery (if enabled).
6. Updates the Flask dashboard with the latest device status.

---

## Installation

Clone the repository

```bash
git clone https://github.com/natgp29/bccn-project-12.git
cd bccn-project-12
```

Install dependencies

```bash
pip install -r requirements.txt
```

---

## Configuration

Edit the `config.json` file to define monitored devices.

Example:

```json
{
  "devices": [
    {
      "name": "Google DNS",
      "ip": "8.8.8.8",
      "ssh_enabled": false
    },
    {
      "name": "Server",
      "ip": "192.168.1.100",
      "ssh_enabled": true
    }
  ]
}
```

---

## Running the Project

Start the application

```bash
python main.py
```

Run the dashboard

```bash
python dashboard.py
```

Open your browser and visit

```
http://localhost:5000
```

---

## Monitoring Workflow

```
           +----------------------+
           | Read Configuration   |
           +----------+-----------+
                      |
                      v
             Ping All Devices
                      |
          +-----------+-----------+
          |                       |
     Device Online          Device Offline
          |                       |
      Update Status         Log Failure
                                  |
                                  v
                      Attempt SSH Recovery
                                  |
                    +-------------+-------------+
                    |                           |
               Success                     Failure
                    |                           |
             Update Dashboard            Log Event
```

---

## Sample Output

```
Device: Google DNS
Status: Online
Latency: 18 ms

Device: Server
Status: Offline
Recovery Attempt: Success
```

---

## Future Improvements

- Email notifications
- SMS alerts
- Telegram integration
- Multi-threaded monitoring
- Database storage
- Docker deployment
- Historical analytics
- Linux support

---

## Learning Outcomes

This project demonstrates:

- Network monitoring concepts
- ICMP communication
- SSH automation
- Flask web development
- Python scripting
- Logging and monitoring
- Basic fault tolerance techniques

---

## License

This project was developed for educational purposes as part of the **Basic Concepts in Computer Networks (BCCN)** coursework.
