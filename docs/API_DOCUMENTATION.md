# API Documentation - Mini-LabKeeper Flask Dashboard

## Base URL
```
http://127.0.0.1:5000
```

## Authentication
Currently **no authentication** (lab environment). For production, implement JWT or API key authentication.

---

## Endpoints

### 1. Dashboard (GET /)

**Description**: Display interactive web dashboard with VM controls

**Request**:
```http
GET / HTTP/1.1
Host: 127.0.0.1:5000
```

**Response**: HTML (200 OK)
```html
<!-- Bootstrap dashboard with VM cards, attack button, logs viewer -->
```

**Example**:
```bash
curl http://127.0.0.1:5000/
```

---

### 2. VM Status (GET /api/status)

**Description**: Get JSON status of all VMs (polling-friendly)

**Request**:
```http
GET /api/status HTTP/1.1
Host: 127.0.0.1:5000
```

**Response** (200 OK):
```json
{
  "vms": {
    "Windows": {
      "name": "Windows10",
      "ip": "192.168.56.10",
      "status": "running"
    },
    "Kali": {
      "name": "Kali",
      "ip": "192.168.56.20",
      "status": "running"
    },
    "Android": {
      "name": "Android",
      "ip": "192.168.56.30",
      "status": "stopped"
    }
  },
  "last_attack": {
    "date": "2026-03-26T14:30:45.123456",
    "success": true,
    "duration": 45.67
  }
}
```

**Status Values**: `running`, `stopped`, `unknown`

**Example**:
```bash
curl http://127.0.0.1:5000/api/status | jq
```

---

### 3. Start VM (POST /vm/<vm_name>/start)

**Description**: Start a virtual machine by name

**Request**:
```http
POST /vm/Windows10/start HTTP/1.1
Host: 127.0.0.1:5000
Content-Type: application/x-www-form-urlencoded
```

**Response Codes**:
- **200 OK** - VM started successfully
- **400 Bad Request** - VM already running
- **404 Not Found** - VM not found
- **500 Internal Server Error** - VirtualBox error

**Success Response** (200):
```json
{
  "success": true,
  "message": "VM 'Windows10' started"
}
```

**Error Response** (400):
```json
{
  "error": "VM 'Windows10' is already running"
}
```

**Valid VM Names**:
- `Windows10`
- `Kali`
- `Android`

**Example**:
```bash
# Start Windows10
curl -X POST http://127.0.0.1:5000/vm/Windows10/start

# Start Kali
curl -X POST http://127.0.0.1:5000/vm/Kali/start
```

---

### 4. Stop VM (POST /vm/<vm_name>/stop)

**Description**: Stop a virtual machine

**Request**:
```http
POST /vm/Windows10/stop HTTP/1.1
Host: 127.0.0.1:5000
```

**Response**:
```json
{
  "success": true,
  "message": "VM 'Windows10' stopped"
}
```

**Error** (already stopped):
```json
{
  "error": "VM 'Windows10' is already stopped"
}
```

**Example**:
```bash
curl -X POST http://127.0.0.1:5000/vm/Windows10/stop
```

---

### 5. Execute Attack (POST /lab/attack)

**Description**: Trigger MS17-010 (EternalBlue) exploitation

⚠️ **Prerequisites**:
- Windows10 VM must be **RUNNING**
- Kali VM must be **RUNNING**
- Metasploit must be installed on Kali
- Network connectivity verified

**Request**:
```http
POST /lab/attack HTTP/1.1
Host: 127.0.0.1:5000
Content-Type: application/x-www-form-urlencoded
```

**Response** (200 OK):
```json
{
  "success": true,
  "message": "Attack executed",
  "return_code": 0,
  "duration": 45.67,
  "log_file": "logs/latest.txt"
}
```

**Error Response** (500):
```json
{
  "error": "Attack execution timeout (5 minutes exceeded)"
}
```

**Attack Flow**:
1. Verifies both VMs are running
2. Executes `scripts/run_attack.sh`
3. Captures stdout/stderr
4. Saves to `logs/latest.txt`
5. Updates `status.json` with attack metadata

**Example**:
```bash
curl -X POST http://127.0.0.1:5000/lab/attack

# With timeout (wait for attack to complete)
curl --max-time 300 -X POST http://127.0.0.1:5000/lab/attack
```

**Response Fields**:
- `success` - Attack completed without errors
- `return_code` - Process exit code (0 = success)
- `duration` - Total execution time (seconds)
- `log_file` - Path to detailed logs

---

### 6. View Logs (GET /log)

**Description**: Display latest attack logs in web browser

**Request**:
```http
GET /log HTTP/1.1
Host: 127.0.0.1:5000
```

**Response**: HTML (200 OK)
```html
<pre>
=== MS17-010 EternalBlue Attack Log ===
Timestamp: 2026-03-26T14:30:45.123456
Duration: 45.67 seconds
Return Code: 0
Status: SUCCESS

--- STDOUT ---
[*] Starting exploitation...
[+] Exploit succeeded!
...

--- STDERR ---
...
</pre>
```

**Example**:
```bash
# Open in browser
open http://127.0.0.1:5000/log

# Or fetch raw text
curl http://127.0.0.1:5000/log
```

---

## Rate Limiting & Error Handling

### Error Responses

All errors return JSON with HTTP status code:

```json
{
  "error": "Description of the error"
}
```

**Common Status Codes**:
| Code | Meaning | Example |
|------|---------|---------|
| 200 | OK | VM started successfully |
| 400 | Bad Request | VM already running |
| 404 | Not Found | VM name doesn't exist |
| 500 | Server Error | VBoxManage command failed |

### Timeouts
- VM start/stop: 10 seconds
- Attack execution: 300 seconds (5 minutes)

---

## Example Workflow

### 1. Check Status
```bash
curl http://127.0.0.1:5000/api/status
```

### 2. Start VMs
```bash
curl -X POST http://127.0.0.1:5000/vm/Windows10/start
curl -X POST http://127.0.0.1:5000/vm/Kali/start
```

### 3. Wait for Boot (~30-60 seconds)
```bash
sleep 60
```

### 4. Verify Running
```bash
curl http://127.0.0.1:5000/api/status | grep -i "running"
```

### 5. Execute Attack
```bash
curl -X POST --max-time 300 http://127.0.0.1:5000/lab/attack
```

### 6. View Logs
```bash
curl http://127.0.0.1:5000/log
```

### 7. Stop VMs for Cleanup
```bash
curl -X POST http://127.0.0.1:5000/vm/Windows10/stop
curl -X POST http://127.0.0.1:5000/vm/Kali/stop
```

---

## Testing with cURL

### Test Attack Endpoint with Details
```bash
curl -v -X POST \
  -H "Content-Type: application/json" \
  http://127.0.0.1:5000/lab/attack
```

### Monitor Attack in Real-Time
```bash
# Terminal 1: Start attack
curl -X POST http://127.0.0.1:5000/lab/attack &

# Terminal 2: Check logs
watch -n 2 "curl http://127.0.0.1:5000/log | tail -20"
```

---

## Future Enhancements

- [ ] WebSocket support for real-time log streaming
- [ ] Authentication & authorization (per-user VM access)
- [ ] VM scheduling (auto-stop after timeout)
- [ ] Attack result metrics dashboard
- [ ] Snapshot rollback automation
- [ ] Email notifications on attack completion

---

**Version**: 1.0  
**Last Updated**: 2026-03-26  
**Status**: Early development (Week 4+)
