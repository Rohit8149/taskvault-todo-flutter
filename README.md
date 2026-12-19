# TaskVault Mobile — Private Personal To-Do App (Flutter)

A cross-platform **Flutter** mobile application paired with a **Node.js / Express.js** and **MongoDB** backend for private multi-user personal task management.

---

## 1. Project Overview & Key Features

TaskVault Mobile gives each user an isolated personal account to manage tasks, priorities, subtasks, deadlines, and account security from their phone.

### Core Features
- **User Accounts & Security:**
  - User registration, login, and logout using **JWT** authentication and **bcryptjs** password hashing.
  - Token version tracking (`tokenVersion`) invalidates all old session tokens automatically whenever the user changes their password or chooses **Sign Out All Sessions**.
- **Task Management:**
  - Create, view, edit, pin, delete, mark complete, and reopen personal tasks.
  - Each task stores `title`, `description`, `priority` (`low`, `medium`, `high`), `dueDate` (date & time), `category`, and checklist `subtasks`.
- **Task Overview, Search & Filtering:**
  - Dedicated **Overview** tab and interactive filter chips for **All**, **Pending**, **Completed**, **Overdue**, and **Upcoming** tasks, plus **Due Today**, **Daily Goal progress**, and completion percentage.
  - Real-time search across title/description/category, priority & category filters, sort modes, and pull-to-refresh.
- **Profile & Password Management:**
  - View and update profile details (`name`, `email`, `bio`, `dailyGoal`, `themePreference`).
  - Change password with current-password verification and automatic token rotation.
- **Mobile-Specific Enhancements:**
  - Material 3 Light/Dark theming, native date & time pickers with quick presets (*Next 6 PM*, *Tomorrow 9 AM*, *Next Week*), interactive subtask checklist toggles, and an in-app **API Base URL** switcher on the Sign In screen for testing on emulators or physical devices.

---

## 2. Technology Stack

| Layer | Technology |
| :--- | :--- |
| **Mobile App** | Flutter (Dart 3, Material 3, `http`, `shared_preferences`, `intl`) |
| **Backend** | Node.js, Express.js (`4.x`), Helmet, CORS, Express Rate Limit |
| **Database** | MongoDB with Mongoose ODM |
| **Authentication** | JSON Web Tokens (`jsonwebtoken`) + `bcryptjs` |
| **Testing** | `flutter test` (model & widget tests) + `node --test` (backend API & isolation suite) |

---

## 3. Privacy & User Isolation Architecture

Every task belongs exclusively to the authenticated user who created it:
1. **No Admin or Sharing Roles:** There is no admin login, no task sharing, and no assigning tasks to other users.
2. **Server-Derived Ownership:** `requireAuth` validates the Bearer JWT (`sub` + `tokenVersion`) and sets `req.userId`. Client-supplied `userId` fields are ignored.
3. **Database-Level Scoping:**
   - Collection queries (`GET /api/tasks`, `GET /api/tasks/stats`, `DELETE /api/tasks/completed`) always scope to `{ userId: req.userId }`.
   - Single-task operations (`GET/PUT/PATCH/DELETE /api/tasks/:id`, `/toggle`, `/subtasks/:subtaskId/toggle`) filter strictly by **`{ _id: taskId, userId: req.userId }`**, returning `404 Task not found` if another user's ID is requested.
4. **Automated Verification:** `backend/tests/api.test.js` verifies cross-user access denial across every route.

---

## 4. Folder Structure

```text
app/
├── backend/
│   ├── .env.example
│   ├── package.json
│   ├── src/
│   │   ├── app.js
│   │   ├── server.js
│   │   ├── config/
│   │   ├── controllers/
│   │   ├── middleware/
│   │   ├── models/
│   │   └── routes/
│   └── tests/
│       └── api.test.js
├── mobile/
│   ├── pubspec.yaml
│   ├── lib/
│   │   ├── main.dart
│   │   ├── config/api_config.dart
│   │   ├── models/
│   │   │   ├── task_model.dart
│   │   │   └── user_model.dart
│   │   ├── services/api_client.dart
│   │   ├── state/app_state.dart
│   │   ├── screens/
│   │   │   ├── auth_screen.dart
│   │   │   ├── home_screen.dart
│   │   │   ├── overview_tab.dart
│   │   │   ├── profile_tab.dart
│   │   │   └── tasks_tab.dart
│   │   └── widgets/
│   │       ├── task_card.dart
│   │       └── task_editor_sheet.dart
│   └── test/widget_test.dart
├── docs/screenshots/
└── README.md
```

---

## 5. Setup, Configuration & Running Locally

### Prerequisites
- **Node.js** `v18+` and **MongoDB** (`mongodb://127.0.0.1:27017` or MongoDB Atlas)
- **Flutter SDK** `3.x+` (tested on Flutter `3.41.9` / Dart `3.11.5`)

### Step 1: Configure & Run the Backend
```bash
cd backend
npm install
cp .env.example .env   # On Windows PowerShell: Copy-Item .env.example .env
```

Set `backend/.env` values locally (never commit `.env` or real secrets):
```env
PORT=5000
MONGODB_URI=mongodb://127.0.0.1:27017/getfly_personal_todo
JWT_SECRET=replace_with_a_long_random_secret_string
JWT_EXPIRES_IN=7d
CORS_ORIGIN=*
```

Run tests and start the API server:
```bash
npm test
npm run dev
```

### Step 2: Run the Flutter Mobile App
```bash
cd mobile
flutter pub get
flutter analyze
flutter test
flutter run
```

#### API URL Notes for Devices & Emulators
- **Android Emulator:** automatically defaults to `http://10.0.2.2:5000/api`.
- **iOS Simulator / Web / Desktop:** automatically defaults to `http://localhost:5000/api`.
- **Physical Phone (same Wi-Fi):** tap **`API: ...`** on the Sign In screen to enter your host LAN IP (e.g. `http://192.168.1.10:5000/api`), or run:
  ```bash
  flutter run --dart-define=API_BASE_URL=http://192.168.1.10:5000/api
  ```

---

## 6. Screenshots

### Sign In & Account Creation
![Mobile Auth Screen](docs/screenshots/01-mobile-auth.png)

### Tasks & Filtering View
![Mobile Tasks View](docs/screenshots/02-mobile-tasks.png)

### Overview & Productivity Analytics
![Mobile Overview Screen](docs/screenshots/03-mobile-overview.png)
