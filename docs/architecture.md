# Khop architecture

Diagrams are Mermaid; GitHub, VS Code (Markdown Preview Mermaid Support) and https://mermaid.live render them.

## 1. System architecture

```mermaid
flowchart LR
  subgraph Phone["Android phone (Flutter app)"]
    UI["Screens<br/>(go_router, Riverpod)"]
    Cache[("drift / SQLite<br/>cache + offline queue")]
    Sec[("Secure storage<br/>tokens")]
    UI <--> Cache
    UI <--> Sec
  end

  subgraph Server["Khop API (Node.js 20, Fastify, TypeScript)"]
    Routes["REST routes<br/>Zod validation"]
    Auth["Auth: OTP + JWT<br/>role & membership checks"]
    Jobs["pg-boss<br/>daily reminder job"]
    Notify["Notification service"]
    Routes --> Auth
    Jobs --> Notify
    Routes --> Notify
  end

  DB[("PostgreSQL 16<br/>Prisma ORM")]
  FCM["Firebase Cloud Messaging"]
  SMS["SMS gateway<br/>(Sparrow SMS / console)"]

  UI -- "HTTPS JSON (Dio)" --> Routes
  Routes <--> DB
  Jobs <--> DB
  Notify -- push --> FCM --> Phone
  Notify -- SMS --> SMS --> Parent["Parent's phone<br/>(any phone, no internet)"]
```

## 2. Entity-relationship diagram

```mermaid
erDiagram
  users ||--o{ refresh_tokens : has
  users ||--o{ devices : "registers FCM token"
  users ||--o| reminder_settings : has
  users ||--o{ notifications : receives
  users ||--o{ staff_memberships : "works at"
  users ||--o{ guardianships : "is guardian in"
  health_posts ||--o{ staff_memberships : employs
  health_posts ||--o{ children : registers
  health_posts ||--o{ messages : "chat thread"
  health_posts ||--o{ vaccination_sessions : plans
  children ||--o{ guardianships : "linked to"
  children ||--o{ doses : "has 18"
  vaccines ||--o{ doses : "scheduled as"
  doses ||--o{ reminder_dispatches : "reminded by"

  users {
    uuid id PK
    string phone UK
    string name
    enum role "parent|staff|admin"
    enum language "en|ne"
  }
  otp_codes {
    uuid id PK
    string phone
    string code_hash "HMAC-SHA256"
    datetime expires_at "5 min"
    int attempts "max 5"
  }
  refresh_tokens {
    uuid id PK
    uuid user_id FK
    string token_hash UK
    uuid family_id "rotation chain"
    datetime revoked_at
  }
  health_posts {
    uuid id PK
    string name
    string join_code UK
    enum status "pending|approved|rejected"
  }
  staff_memberships {
    uuid id PK
    uuid user_id FK
    uuid health_post_id FK
    enum role "incharge|fchv|health_worker"
    enum status "pending|approved|rejected"
  }
  children {
    uuid id PK
    string name
    date dob_ad "source of truth"
    string guardian_phone "indexed"
    uuid health_post_id FK "indexed"
  }
  guardianships {
    uuid user_id FK
    uuid child_id FK
  }
  vaccines {
    string id PK "e.g. OPV1"
    string name_en
    string name_ne
    enum offset_unit "day|month"
    int offset_value
  }
  doses {
    uuid id PK
    uuid child_id FK
    string vaccine_id FK
    date due_date
    enum status "due|given_by_parent|verified|missed"
    uuid recorded_by
    uuid verified_by
    string lot_number
  }
  notifications {
    uuid id PK
    uuid user_id FK
    string title_en
    string title_ne
    jsonb data "route to open"
    datetime read_at
  }
  reminder_settings {
    uuid user_id PK
    bool push_on
    bool sms_on
    int days_before "default 3"
  }
  sms_log {
    uuid id PK
    string phone
    string kind
    string status
  }
  messages {
    uuid id PK
    uuid health_post_id FK
    uuid parent_user_id FK
    uuid sender_id FK
    string body
  }
```

Unique constraint: `doses(child_id, vaccine_id)`. Indexes: `doses(status, due_date)`, `children(guardian_phone)`,
`children(health_post_id)`, `notifications(user_id, read_at)`.

## 3. Authentication sequence

```mermaid
sequenceDiagram
  autonumber
  actor U as User
  participant A as Flutter app
  participant S as Khop API
  participant D as PostgreSQL
  participant G as SMS gateway

  U->>A: Enter phone, choose role
  A->>S: POST /auth/otp/request {phone}
  S->>D: Count codes for phone (rate limit 3 / 10 min, 10 / day)
  S->>D: Store HMAC(code), expires in 5 min
  S->>G: Send 6-digit code
  G-->>U: SMS
  U->>A: Type code
  A->>S: POST /auth/otp/verify {phone, code, role}
  S->>D: Find live code, check attempts (< 5), compare hash
  alt wrong code
    S->>D: attempts + 1
    S-->>A: 401 "Wrong code, N attempts left"
  else correct
    S->>D: Mark code used, create/find user
    S->>D: Store HMAC(refresh token) with family id
    S-->>A: access JWT (15 min) + refresh token + profile
    A->>A: Save tokens in secure storage
  end
  Note over A,S: Later: any request returns 401 when the access token expires
  A->>S: POST /auth/refresh {refreshToken}
  S->>D: Revoke old token, issue new one in same family
  S-->>A: New access + refresh token
  Note over S,D: Re-using a revoked refresh token revokes the whole family
```

## 4. Daily reminder job

```mermaid
flowchart TD
  Cron["pg-boss schedule<br/>08:00 Asia/Kathmandu"] --> Missed["Mark doses with due_date &lt; today<br/>and status 'due' as 'missed'"]
  Missed --> Load["Load open doses due in the next 14 days<br/>or overdue by 7 / 14 / 28 days"]
  Load --> Linked{"Child has a guardian<br/>with a Khop account?"}
  Linked -- yes --> Settings["Read reminder_settings<br/>(push_on, sms_on, days_before)"]
  Settings --> Kind{"Today matches<br/>days_before / day before /<br/>on the day / overdue nudge?"}
  Kind -- no --> Skip["Skip"]
  Kind -- yes --> Claim{"Insert reminder_dispatches<br/>(dose, user, kind) unique"}
  Claim -- already sent --> Skip
  Claim -- new --> InApp["Create notification (EN + NE)"]
  InApp --> Push{"push_on?"}
  Push -- yes --> FCM["Send FCM push in user's language"]
  InApp --> SmsOn{"sms_on?"}
  SmsOn -- yes --> SendSms["SMS in chosen language<br/>(BS date, Devanagari digits)"]
  Linked -- no --> Default["Defaults: 3 days before + overdue nudges"]
  Default --> Claim2{"Claim dispatch"}
  Claim2 -- new --> SmsOnly["Nepali SMS to guardian_phone"]
  SendSms --> Log[("sms_log")]
  SmsOnly --> Log
```

## 5. Dose status life cycle

```mermaid
stateDiagram-v2
  [*] --> due: child created (due date in future)
  [*] --> missed: child created (due date passed)
  due --> missed: nightly job, date passed
  due --> given_by_parent: parent "Mark as given" (light green)
  missed --> given_by_parent: parent "Mark as given"
  given_by_parent --> due: parent "Undo" / staff "Not given"
  given_by_parent --> verified: staff "Verify" (solid green)
  due --> verified: staff "Record a dose"
  missed --> verified: staff "Record a dose"
  verified --> [*]
```

## 6. Offline marking (app)

```mermaid
sequenceDiagram
  actor P as Parent
  participant UI as Mark as given screen
  participant Q as drift queue
  participant S as Khop API
  P->>UI: Save as given
  UI->>S: POST /doses/mark
  alt online
    S-->>UI: Updated child
  else no connection
    UI->>Q: enqueue(POST /doses/mark, body, childId)
    UI-->>P: "Saved on this phone" (dose shows light green + "waiting to sync")
    Note over Q,S: On app resume, every 30 s, or after any successful request
    Q->>S: Replay in order (endpoint is idempotent)
    S-->>Q: 200 → remove from queue
  end
```
