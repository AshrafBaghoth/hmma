# Engineering Rules — Aden Freelance Marketplace

> Mandatory engineering standards for all development, refactoring, and AI-assisted code generation.

# 1. Project Overview

Build a production-ready Flutter mobile application connecting freelancers (talents) with business owners in Aden, Yemen.

## User Roles

- **Talent / Freelancer:** Creates a professional profile, browses tasks, submits proposals, communicates with business owners, delivers work, and receives ratings.
- **Business Owner:** Creates a business profile, publishes tasks, discovers talents, reviews proposals, communicates with freelancers, approves deliveries, and rates completed work.

## MVP Features

1. Authentication and onboarding.
2. Role selection and profile management.
3. Talent profiles and portfolios.
4. Task creation and discovery.
5. Task search and filtering.
6. Proposal submission and management.
7. Direct messaging.
8. Task execution and delivery.
9. Delivery approval.
10. Ratings and reviews.

Do not introduce complex payments, escrow, subscriptions, or unnecessary enterprise features into the MVP.

---

# 2. Mandatory Technology Stack

| Area | Technology |
|---|---|
| Framework | Flutter |
| Language | Dart |
| Architecture | Clean Architecture |
| Organization | Feature-First |
| State Management | flutter_bloc / Cubit |
| Backend | Appwrite |
| Authentication | Appwrite Account |
| Database | Appwrite Databases / TablesDB |
| File Storage | Appwrite Storage |
| Realtime | Appwrite Realtime |
| Server-side Logic | Appwrite Functions |
| Navigation | go_router |
| Dependency Injection | get_it |
| Models | freezed + json_serializable |
| Localization | Flutter gen-l10n |
| Testing | flutter_test, bloc_test, mocktail |
| Code Generation | build_runner |

Use the official Appwrite Flutter SDK.

Use stable, mutually compatible package versions. Check SDK compatibility before upgrading dependencies.

---

# 3. Architecture Rules

## 3.1 Feature-First Architecture

Organize the project around business features, not global technical layers.

Every feature must own its presentation, domain, and data layers.

## Required Project Structure

```text
lib/
├── main.dart
├── bootstrap.dart
│
├── app/
│   ├── app.dart
│   ├── router/
│   │   ├── app_router.dart
│   │   └── route_names.dart
│   ├── theme/
│   │   ├── app_theme.dart
│   │   ├── app_colors.dart
│   │   ├── app_typography.dart
│   │   └── app_spacing.dart
│   └── localization/
│
├── core/
│   ├── constants/
│   ├── errors/
│   ├── extensions/
│   ├── helpers/
│   ├── services/
│   ├── utils/
│   ├── validators/
│   ├── widgets/
│   └── di/
│
├── features/
│   ├── authentication/
│   │   ├── data/
│   │   │   ├── datasources/
│   │   │   ├── models/
│   │   │   └── repositories/
│   │   ├── domain/
│   │   │   ├── entities/
│   │   │   ├── repositories/
│   │   │   └── usecases/
│   │   └── presentation/
│   │       ├── cubit/
│   │       ├── pages/
│   │       └── widgets/
│   │
│   ├── onboarding/
│   ├── profiles/
│   ├── tasks/
│   ├── proposals/
│   ├── messaging/
│   ├── deliveries/
│   └── reviews/
│
└── generated/
```

Each feature must follow the same architectural principles.

Avoid unnecessary abstractions and empty folders.

## 3.2 Clean Architecture Dependency Rules

```text
Presentation → Domain ← Data
```

### Presentation Layer

Responsible for:
- Screens and UI components.
- Cubits and states.
- User interactions.
- Rendering application states.

Rules:
- Never call Appwrite directly.
- Never contain database queries.
- Never implement business logic inside widgets.
- Communicate with domain use cases.
- Keep widgets small and reusable.

### Domain Layer

Responsible for:
- Business entities.
- Repository contracts.
- Use cases.
- Business rules.

Rules:
- Must remain independent of Flutter.
- Must not import Appwrite packages.
- Must not depend on presentation or data layers.
- Keep business logic independent of infrastructure.

### Data Layer

Responsible for:
- Appwrite integration.
- Remote data sources.
- DTOs and serialization.
- Repository implementations.
- Mapping between models and domain entities.

Rules:
- All Appwrite operations belong in data sources.
- Repository implementations must implement domain contracts.
- Convert Appwrite exceptions into application-level failures.
- Never expose Appwrite response objects directly to the UI.

---

# 4. State Management — Cubit

Use Cubit as the default state management solution.

Use `flutter_bloc`.

Do not introduce additional state management libraries without a strong architectural reason.

## Naming Convention

```text
TasksCubit
TasksState
TasksInitial
TasksLoading
TasksLoaded
TasksFailure
```

## Rules

1. One Cubit per independent feature workflow or screen responsibility.
2. Keep Cubits focused and small.
3. Never put UI code inside Cubits.
4. Never access Appwrite directly from Cubits.
5. Inject use cases through constructors.
6. Use immutable states.
7. Prefer Freezed for complex state models.
8. Handle loading, success, empty, and error states.
9. Prevent duplicate submissions.
10. Dispose resources and subscriptions correctly.

## Example

```dart
class TasksCubit extends Cubit<TasksState> {
  final GetTasksUseCase getTasks;

  TasksCubit(this.getTasks) : super(const TasksInitial());

  Future<void> loadTasks() async {
    emit(const TasksLoading());

    final result = await getTasks();

    result.fold(
      (failure) => emit(TasksFailure(failure.message)),
      (tasks) => emit(
        tasks.isEmpty
            ? const TasksEmpty()
            : TasksLoaded(tasks),
      ),
    );
  }
}
```

Use:
- `BlocBuilder` for UI rendering.
- `BlocListener` for side effects.
- `BlocSelector` for selective rebuilds.

---

# 5. Appwrite Backend Architecture

Appwrite is the primary backend.

Use the official Flutter SDK and the following Appwrite services:

| Service | Responsibility |
|---|---|
| Account | Authentication and sessions |
| Databases / TablesDB | Application data |
| Storage | Images and attachments |
| Realtime | Live messaging and updates |
| Functions | Trusted server-side operations |

Centralize Appwrite client configuration and service initialization.

Never instantiate independent Appwrite clients throughout the application.

## 5.1 Appwrite Client Configuration

Create a centralized Appwrite configuration.

Recommended structure:

```text
core/
└── services/
    └── appwrite/
        ├── appwrite_client.dart
        ├── appwrite_account_service.dart
        ├── appwrite_database_service.dart
        ├── appwrite_storage_service.dart
        ├── appwrite_realtime_service.dart
        └── appwrite_function_service.dart
```

Example:

```dart
class AppwriteConfig {
  static const endpoint = String.fromEnvironment(
    'APPWRITE_ENDPOINT',
  );

  static const projectId = String.fromEnvironment(
    'APPWRITE_PROJECT_ID',
  );
}
```

Initialize the client once during application bootstrap.

```dart
final client = Client()
    .setEndpoint(AppwriteConfig.endpoint)
    .setProject(AppwriteConfig.projectId);
```

Use the SDK's appropriate platform configuration where required.

Never place server API keys in the Flutter application.

## 5.2 Authentication — Appwrite Account

Use Appwrite Account for authentication.

Required functionality:
- User registration.
- Email/password login.
- Phone authentication when the required provider is configured.
- Logout.
- Session restoration.
- Password recovery.
- Authentication state handling.
- Session expiration handling.

Rules:
- Use Appwrite-managed sessions.
- Never store passwords manually.
- Never expose session secrets in logs.
- Verify authentication state before accessing protected application functionality.
- Keep application profile data separate from authentication credentials.
- Do not assume authentication automatically grants authorization.

Create an application profile document associated with the Appwrite user ID.

Example:

```text
profiles
├── $id
├── user_id
├── full_name
├── email
├── phone
├── role
├── avatar_id
├── created_at
└── updated_at
```

Use the Appwrite authenticated user's ID as the ownership reference.

## 5.3 Database Design

Use Appwrite Databases / TablesDB consistently.

Choose one supported database API for the project and use it consistently. Do not mix document-based and table-based approaches without an explicit architectural reason.

Recommended collections or tables:

```text
profiles
talent_profiles
business_profiles
skills
talent_skills
portfolio_items
tasks
proposals
conversations
conversation_participants
messages
deliveries
reviews
```

### Database Rules

- Use stable unique document or row IDs.
- Use authenticated user IDs for ownership relationships.
- Define required attributes and data types.
- Define indexes for frequently queried fields.
- Define appropriate relationship strategies.
- Validate required fields.
- Use server-generated timestamps where possible.
- Keep database schema documented.
- Use version-controlled schema and deployment configuration.
- Avoid duplicated information.
- Avoid unnecessary nested structures.
- Paginate large queries.
- Never assume a query limit returns all records.

Important:

Appwrite does not provide PostgreSQL-style relational transactions in every configuration. Do not assume that multiple database operations are automatically atomic.

For critical multi-record operations, use a trusted Appwrite Function or a supported transaction mechanism in the selected Appwrite version.

## 5.4 Database Permissions and Authorization

Permissions are mandatory.

Apply least-privilege access to every collection, table, document, row, and file.

Use Appwrite's permission model:
- Read.
- Create.
- Update.
- Delete.

### Profiles

- Users can read public profile information.
- Users can update only their own profile.
- Private information must not be publicly accessible.
- Never trust a client-supplied owner ID.

### Tasks

- Authenticated users can browse published tasks.
- Only business owners can create tasks under their own identity.
- Only the task owner can modify or close their tasks.
- Draft tasks must not be publicly visible.

### Proposals

- Freelancers can create proposals for eligible tasks.
- Freelancers can read their own proposals.
- Task owners can read proposals submitted to their tasks.
- Only authorized participants can change proposal status.

### Messages

- Only conversation participants can read messages.
- Only conversation participants can send messages.
- Users cannot join unauthorized conversations.
- Conversation membership must be validated by trusted backend logic.

### Deliveries

- Only the assigned freelancer can submit a delivery.
- Only the task owner can approve or request revisions.
- Private delivery files must not be publicly accessible.

### Reviews

- Only eligible participants can submit reviews.
- Prevent duplicate reviews.
- Reviews must be associated with completed tasks.

Important security rules:

1. Collection-level permissions are not a substitute for document-level permissions.
2. Understand the exact permission behavior of the selected Appwrite database API.
3. Use document security where supported and required.
4. Do not enable broad public write permissions.
5. Do not trust client-side role checks.
6. Validate critical authorization on trusted server-side operations.
7. Test unauthorized access using multiple accounts.
8. Never assume hiding a button protects an operation.

## 5.5 Storage Security

Use Appwrite Storage for:
- Profile pictures.
- Portfolio images.
- Delivery attachments.

Recommended buckets:

```text
profile-avatars
portfolio-files
delivery-attachments
```

Rules:
- Configure permissions for each bucket.
- Use private files for sensitive content.
- Restrict upload and deletion to authorized owners.
- Validate file sizes.
- Validate MIME types and extensions.
- Generate unique file IDs.
- Never trust filenames supplied by users.
- Never expose private files through public URLs.
- Use authenticated file access or suitable temporary access mechanisms.
- Restrict image and attachment formats.
- Enforce reasonable upload size limits.

Do not store binary files directly inside database records.

Store file IDs and required metadata in the database.

## 5.6 Realtime

Use Appwrite Realtime for:
- New messages.
- Conversation updates.
- Proposal status changes.
- Delivery status changes.
- Task status changes.

Rules:
- Subscribe only to required channels.
- Validate channel authorization.
- Never subscribe to sensitive global data unnecessarily.
- Dispose subscriptions when leaving the relevant workflow.
- Handle reconnections.
- Handle duplicate events.
- Do not treat realtime events as a replacement for database persistence.
- Refresh authoritative data when event consistency is uncertain.

## 5.7 Appwrite Functions

Use Appwrite Functions for trusted operations.

Examples:
- Accepting a proposal.
- Assigning a freelancer to a task.
- Validating task status transitions.
- Approving a delivery.
- Preventing duplicate reviews.
- Managing sensitive role changes.
- Performing multi-record operations.
- Sending notifications.

Rules:
- Never expose API keys in Flutter.
- Validate every function input.
- Verify the authenticated user's identity.
- Enforce resource ownership.
- Validate business rules on the server.
- Use least-privilege API scopes.
- Do not trust client-supplied roles or ownership identifiers.
- Return structured errors.
- Make critical operations safe against duplicate execution.

Use the appropriate Appwrite execution authentication and trusted server-side SDK capabilities for the deployed Appwrite version.

---

# 6. Security Standards

Security is mandatory for every feature.

## 6.1 Secrets Management

NEVER:
- Hardcode Appwrite API keys.
- Commit secrets to Git.
- Expose server API credentials.
- Store passwords manually.
- Log session tokens.
- Use administrator credentials from Flutter.
- Assume compiled application environment variables are secret.

The Appwrite endpoint and project ID are public client configuration values.

Server API keys must exist only in trusted server-side environments.

## 6.2 Input Validation

Validate data on both client and server.

Examples:
- Email.
- Phone number.
- Password requirements.
- Task title.
- Task description.
- Budget.
- Delivery attachments.
- Message length.
- Proposal price.
- Estimated completion time.

Never rely exclusively on Flutter-side validation.

## 6.3 Authorization

Supported application roles:

```text
talent
business_owner
```

Rules:
- A talent cannot publish tasks as a business owner.
- A business owner cannot submit proposals as a talent unless explicitly supported by the product.
- Users cannot modify another user's data.
- Users cannot approve their own deliveries.
- Only authorized participants can access conversations.
- Only authorized users can change task or proposal statuses.

Enforce authorization using Appwrite permissions and trusted Functions where appropriate.

## 6.4 Sensitive Data

- Do not log passwords or authentication tokens.
- Never expose private user information unnecessarily.
- Use secure session handling.
- Avoid unnecessary local persistence.
- Handle session expiration safely.
- Do not return internal backend errors to users.
- Protect private portfolio and delivery files.

---

# 7. Business Logic and Workflow Rules

Use explicit status values.

## Task Status

```text
draft
open
in_progress
submitted
completed
cancelled
```

## Proposal Status

```text
pending
accepted
rejected
withdrawn
```

## Delivery Status

```text
pending_review
approved
revision_requested
```

## Workflow

```text
Task Published
      ↓
Proposal Submitted
      ↓
Proposal Accepted
      ↓
Task In Progress
      ↓
Work Delivered
      ↓
Owner Reviews Delivery
      ↓
Delivery Approved
      ↓
Task Completed
      ↓
Both Parties Can Review
```

Rules:
- Only the task owner can accept a proposal.
- A single-assignment task must have at most one accepted proposal.
- Only the assigned freelancer can submit delivery.
- Only the task owner can approve delivery.
- Reviews are allowed only after completion.
- Prevent duplicate reviews.
- Enforce valid status transitions on the backend.
- Use server-side validation for all critical operations.

---

# 8. UI/UX Design System

The application must be modern, professional, minimal, and trustworthy.

Prioritize clarity and accessibility.

## 8.1 Official Brand Colors

The only core brand colors are:

| Color | Hex | Usage |
|---|---|---|
| Primary Purple | #9400D3 | Primary buttons, active states, highlights |
| Black | #000000 | Primary text |
| White | #FFFFFF | Backgrounds and surfaces |

```dart
class AppColors {
  static const Color primary = Color(0xFF9400D3);
  static const Color black = Color(0xFF000000);
  static const Color white = Color(0xFFFFFFFF);

  static const Color background = Color(0xFFFFFFFF);
  static const Color surface = Color(0xFFFFFFFF);

  static const Color textPrimary = Color(0xFF000000);
  static const Color textSecondary = Color(0xFF666666);

  static const Color border = Color(0xFFEAEAEA);
  static const Color error = Color(0xFFDC2626);
  static const Color success = Color(0xFF16A34A);
}
```

Semantic and neutral colors are allowed for accessibility and feedback, but the core brand identity must remain purple, black, and white.

## 8.2 Design Principles

- Minimalist layouts.
- Clear visual hierarchy.
- Consistent spacing.
- Rounded cards and buttons.
- Subtle shadows.
- Avoid unnecessary gradients.
- Avoid excessive borders.
- Avoid visual clutter.
- Meaningful icons.
- One clear primary action per screen.
- Consistent typography.

## 8.3 Spacing

```text
4px   - Extra small
8px   - Small
12px  - Medium small
16px  - Medium
20px  - Large
24px  - Extra large
32px  - Section spacing
40px  - Major separation
```

Use a consistent spacing system.

## 8.4 Reusable Components

```text
core/widgets/
├── app_button.dart
├── app_text_field.dart
├── app_app_bar.dart
├── app_loading.dart
├── app_error_widget.dart
├── app_empty_state.dart
├── app_avatar.dart
├── app_card.dart
├── app_bottom_navigation.dart
└── app_confirmation_dialog.dart
```

Build reusable components when they provide meaningful reuse.

## 8.5 UI States

Every data-driven screen must support:

1. Initial.
2. Loading.
3. Success.
4. Empty.
5. Error.
6. Refresh where applicable.

Never leave screens blank during loading or failures.

Use skeleton loaders where appropriate.

## 8.6 Responsive Design

- Support different Android and iOS screen sizes.
- Avoid fixed dimensions for major layouts.
- Use SafeArea.
- Support keyboard visibility.
- Prevent overflow.
- Support accessibility text scaling.
- Prefer touch targets of at least 48x48 logical pixels.

## 8.7 Localization and RTL

Primary language: Arabic.

Secondary language: English.

Requirements:
- Full Arabic RTL support.
- Full English LTR support.
- Use Flutter gen-l10n.
- Never hardcode UI labels.
- Use directional padding and alignment.
- Format dates and numbers based on locale.
- Use Arabic-compatible fonts.
- Test every major screen in both directions.

## 8.8 Navigation

Use go_router.

Main navigation:

```text
Home
Proposals / Messages
My Tasks
Profile
```

Rules:
- Protect authenticated routes.
- Redirect unauthenticated users to login.
- Handle incomplete profiles.
- Use role-aware navigation.
- Avoid unnecessary navigation stack duplication.

---

# 9. Feature Implementation Standards

## Authentication
- Onboarding.
- Role selection.
- Registration.
- Login.
- Password recovery.
- Session restoration.
- Logout.

## Profiles

Talent:
- Full name.
- Profile image.
- Specialty.
- Skills.
- Bio.
- Portfolio.

Business:
- Owner name.
- Business name.
- Business description.
- City and district.

## Tasks
- Create.
- Edit.
- Publish.
- Browse.
- Search.
- Filter.
- View details.
- Close.

Default geographic scope: Aden, Yemen.

Keep city and district as database fields rather than hardcoded filtering assumptions.

## Proposals
- Submit proposal.
- Proposed price.
- Estimated duration.
- Message.
- Accept or reject.
- Proposal history.

## Messaging
- Appwrite Realtime.
- Conversation participants.
- Message timestamps.
- Paginated history.
- Sending states.
- Reconnection handling.
- Duplicate event protection.

## Deliveries
- Submit delivery.
- Upload attachments.
- Submit external links.
- Approve delivery.
- Request revision.
- Track status.

## Reviews
- Star rating.
- Optional feedback.
- One eligible review per reviewer per completed transaction.
- Rating summaries.
- Duplicate submission prevention.

---

# 10. Performance Standards

- Paginate large datasets.
- Avoid fetching unnecessary attributes.
- Optimize images before upload.
- Cache network images where appropriate.
- Avoid unnecessary widget rebuilds.
- Dispose controllers and subscriptions.
- Avoid expensive work inside build().
- Use lazy lists.
- Optimize Appwrite queries and indexes.
- Avoid unnecessary Realtime subscriptions.
- Handle offline and timeout conditions.

Profile before introducing complex optimizations.

---

# 11. Error Handling

Create a unified error-handling system.

Recommended failures:

```text
ServerFailure
NetworkFailure
AuthenticationFailure
AuthorizationFailure
ValidationFailure
NotFoundFailure
StorageFailure
UnknownFailure
```

Rules:
- Convert Appwrite exceptions into domain-friendly failures.
- Never expose raw exceptions directly to users.
- Preserve safe diagnostic information.
- Show localized error messages.
- Handle timeouts and offline states.
- Never silently swallow exceptions.

Use one consistent Result or Either approach throughout the project.

---

# 12. Testing Standards

## Unit Tests

Test:
- Use cases.
- Repository implementations.
- Business rules.
- Validators.
- Status transitions.

## Cubit Tests

Test:
- Initial states.
- Loading states.
- Successful responses.
- Empty responses.
- Failure states.
- Duplicate submission prevention.

Use bloc_test and mocktail.

## Widget Tests

Test:
- Screens.
- Forms.
- Validation.
- Navigation.
- Loading and empty states.
- Arabic and English rendering.

## Integration Tests

Test the full marketplace workflow:

1. Register as a talent.
2. Complete talent profile.
3. Register as a business owner.
4. Publish a task.
5. Submit a proposal.
6. Accept a proposal.
7. Exchange messages.
8. Submit delivery.
9. Approve delivery.
10. Submit reviews.

Security testing must include:
- Unauthorized document access.
- Unauthorized document modification.
- Unauthorized file access.
- Unauthorized messaging.
- Invalid role operations.
- Duplicate proposal acceptance.
- Duplicate reviews.
- Expired sessions.

---

# 13. Dependency Injection

Use get_it.

Register:
- Appwrite client.
- Appwrite services.
- Remote data sources.
- Repository implementations.
- Use cases.
- Cubits.

Rules:
- Use lazy singletons for long-lived services.
- Use factories for short-lived Cubits.
- Organize registrations by feature.
- Avoid scattered service locator calls.

Example:

```dart
final getIt = GetIt.instance;

Future<void> configureDependencies() async {
  // Register Appwrite client.
  // Register Appwrite services.
  // Register feature data sources.
  // Register repositories.
  // Register use cases.
  // Register Cubit factories.
}
```

---

# 14. Git and Development Workflow

Commit naming:

```text
feat: add talent profile
feat: implement task publishing
fix: prevent duplicate proposals
refactor: separate task repository
test: add proposal cubit tests
docs: update architecture rules
```

Branches:

```text
main
develop
feature/*
bugfix/*
hotfix/*
```

Rules:
- Never commit secrets.
- Keep commits focused.
- Version-control schema and deployment configuration.
- Test before merging.
- Keep .gitignore updated.

---

# 15. AI Coding Agent Rules

These rules are mandatory for Cursor, Claude Code, ChatGPT, Windsurf, and other coding agents.

1. Read this rules.md before modifying code.
2. Inspect the existing project structure.
3. Respect existing architecture.
4. Do not rewrite working code unnecessarily.
5. Do not add dependencies without justification.
6. Never bypass Clean Architecture.
7. Never access Appwrite directly from UI or Cubits.
8. Never put business logic inside widgets.
9. Never invent database schemas without checking existing definitions.
10. Never create fake implementations when real backend integration is requested.
11. Never weaken Appwrite permissions to make a feature work.
12. Never expose API keys.
13. Always implement all UI states.
14. Always support Arabic RTL and English LTR.
15. Reuse the official design system.
16. Write tests for important business logic.
17. Run formatter and analyzer after changes.
18. Review authorization and security.
19. Explain important architectural decisions.
20. Keep changes limited to the requested feature.

## Mandatory Implementation Workflow

```text
1. Understand the requirement.
2. Inspect existing architecture.
3. Identify affected features.
4. Inspect Appwrite schema and permissions.
5. Define domain entities and contracts.
6. Implement remote data sources.
7. Implement repositories.
8. Implement use cases.
9. Implement Cubit and states.
10. Build UI using shared components.
11. Add localization.
12. Write tests.
13. Run formatter and analyzer.
14. Review Appwrite permissions.
15. Summarize changes and remaining work.
```

Never skip security or architectural reviews.

---

# 16. Definition of Done

A feature is complete only when:

- [ ] Feature-first Clean Architecture is followed.
- [ ] Domain logic is independent of Flutter and Appwrite.
- [ ] Appwrite integration is isolated in the data layer.
- [ ] Cubit manages presentation state.
- [ ] Loading, success, empty, and error states exist.
- [ ] UI follows the design system.
- [ ] Arabic and English localization work.
- [ ] RTL and LTR are verified.
- [ ] Appwrite permissions are configured.
- [ ] Input validation exists on client and trusted backend.
- [ ] Sensitive data is protected.
- [ ] Important business logic has tests.
- [ ] No analyzer errors remain.
- [ ] No secrets are committed.
- [ ] Real backend permissions have been tested.

---

# 17. Final Engineering Principles

Always prioritize:

1. Security over convenience.
2. Maintainability over shortcuts.
3. Simplicity over unnecessary abstraction.
4. User experience over technical complexity.
5. Reusability where it creates real value.
6. Backend authorization over client-side assumptions.
7. Clean Architecture over tightly coupled code.
8. Consistency over individual preferences.
9. MVP scope over premature expansion.
10. Tested functionality over code that merely compiles.

**Ultimate goal:** Build a secure, scalable, maintainable, and beautiful Flutter marketplace that connects talents and business owners in Aden and enables them to collaborate with confidence.