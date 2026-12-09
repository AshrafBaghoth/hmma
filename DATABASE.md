# DATABASE.md
# Aden Freelance Marketplace — Appwrite Database Architecture

**Project:** Aden Freelance Marketplace  
**Platform:** Flutter  
**Backend:** Appwrite  
**Database:** Appwrite TablesDB (or the selected supported Appwrite database API)  
**Architecture:** Feature-First Clean Architecture  
**State Management:** Cubit  
**Primary Region:** Aden, Yemen  
**Document Version:** 1.0

---

# 1. Database Architecture Overview

## 1.1 Purpose

This document defines the complete backend database architecture for the Aden Freelance Marketplace.

It serves as the single source of truth for:

- Database structure.
- Tables and attributes.
- Relationships.
- Indexes.
- Permissions.
- Storage buckets.
- Data validation.
- Business rules.
- Backend operations.
- Realtime subscriptions.
- Security requirements.

All Flutter developers and AI coding agents MUST follow this document.

Never invent, rename, or modify database fields without updating this document.

## 1.2 Backend Services

Use Appwrite as the primary backend.

| Appwrite Service | Responsibility |
|---|---|
| Account | Authentication and sessions |
| TablesDB | Structured application data |
| Storage | Images and attachments |
| Realtime | Live updates and messaging |
| Functions | Trusted business operations |

Use one consistent database API throughout the project.

## 1.3 Database Naming

Use the following naming conventions:

- Database IDs: lowercase kebab-case.
- Table IDs: lowercase snake_case.
- Column IDs: lowercase snake_case.
- Enum values: lowercase snake_case.
- Storage bucket IDs: lowercase kebab-case.
- Function IDs: lowercase kebab-case.

Recommended database ID:

`aden_marketplace`

---

# 2. Database Entity Relationship

## 2.1 Main Database Tables

The MVP requires the following tables:

| Table | Purpose |
|---|---|
| profiles | Common user information |
| talent_profiles | Freelancer-specific information |
| business_profiles | Business-specific information |
| skills | Available skills |
| talent_skills | Talent-to-skill relationships |
| portfolio_items | Freelancer portfolio |
| tasks | Published freelance tasks |
| proposals | Freelancer offers |
| conversations | Chat conversations |
| conversation_participants | Conversation membership |
| messages | Chat messages |
| deliveries | Work submissions |
| reviews | Ratings and feedback |

## 2.2 Relationship Diagram

```mermaid
erDiagram
    PROFILES ||--o| TALENT_PROFILES : has
    PROFILES ||--o| BUSINESS_PROFILES : has
    PROFILES ||--o{ PORTFOLIO_ITEMS : owns
    PROFILES ||--o{ TASKS : publishes
    PROFILES ||--o{ PROPOSALS : submits
    PROFILES ||--o{ MESSAGES : sends
    PROFILES ||--o{ REVIEWS : writes

    SKILLS ||--o{ TALENT_SKILLS : referenced_by
    TALENT_PROFILES ||--o{ TALENT_SKILLS : has

    TASKS ||--o{ PROPOSALS : receives
    TASKS ||--o| CONVERSATIONS : has
    TASKS ||--o{ DELIVERIES : receives
    TASKS ||--o{ REVIEWS : receives

    CONVERSATIONS ||--o{ CONVERSATION_PARTICIPANTS : contains
    CONVERSATIONS ||--o{ MESSAGES : contains

    PROFILES ||--o{ CONVERSATION_PARTICIPANTS : joins
    PROFILES ||--o{ DELIVERIES : submits
```

Important: Appwrite TablesDB does not automatically enforce all relational integrity and cascade behavior like a traditional relational database with foreign keys. Implement relationship validation through trusted Functions and controlled database operations.

---

# 3. Common Database Standards

## 3.1 Primary IDs

Use Appwrite-generated unique IDs.

Each table must have its native row ID.

Do not create an additional `id` column when the native `$id` is sufficient.

For references to other records, use explicit columns such as:

- `user_id`
- `task_id`
- `proposal_id`
- `conversation_id`

These values must contain valid Appwrite record IDs.

## 3.2 Timestamps

Use consistent ISO 8601 UTC timestamps when storing timestamps as strings.

Example:

`2026-12-03T10:30:00.000Z`

For database-native datetime attributes, use the format supported by the selected Appwrite version.

Recommended common fields:

- `created_at`
- `updated_at`

Use server-generated timestamps for security-sensitive operations.

Never trust client-generated timestamps for approvals, task assignment, or other critical transactions.

## 3.3 Data Validation

Every table must define:

- Required fields.
- Appropriate maximum lengths.
- Correct data types.
- Valid enum values.
- Appropriate indexes.
- Appropriate permissions.

Never rely exclusively on Flutter validation.

---

# 4. Database Schema

## 4.1 profiles

**Purpose:** Stores common information for all authenticated users.

Table ID: `profiles`

| Column | Type | Required | Description |
|---|---|---|---|
| user_id | string | Yes | Appwrite Account user ID |
| full_name | string | Yes | User's full name |
| email | string | No | Email address |
| phone | string | No | Phone number |
| role | enum/string | Yes | talent or business_owner |
| avatar_file_id | string | No | Storage file ID |
| city | string | Yes | Default Aden |
| district | string | No | District in Aden |
| bio | string | No | Short biography |
| is_active | boolean | Yes | Account availability |
| is_verified | boolean | Yes | Verification status |
| created_at | datetime/string | Yes | Creation timestamp |
| updated_at | datetime/string | Yes | Last update |

### Constraints

- `user_id` must be unique.
- Role must be `talent` or `business_owner`.
- Users can update only their own permitted profile fields.
- Users cannot change their own verification status.
- Users cannot grant themselves privileged roles.
- Email and phone must not be publicly exposed unnecessarily.

### Indexes

- Unique index: `user_id`
- Index: `role`
- Index: `city`
- Index: `is_active`

---

## 4.2 talent_profiles

**Purpose:** Stores freelancer-specific information.

Table ID: `talent_profiles`

| Column | Type | Required | Description |
|---|---|---|---|
| user_id | string | Yes | Owner's profile ID |
| specialty | string | Yes | Main professional specialty |
| experience_level | enum/string | No | beginner, intermediate, expert |
| hourly_rate | double | No | Optional hourly rate |
| availability | boolean | Yes | Available for new work |
| completed_tasks_count | integer | Yes | Completed tasks |
| average_rating | double | Yes | Average rating |
| created_at | datetime/string | Yes | Creation date |
| updated_at | datetime/string | Yes | Update date |

### Constraints

- One talent profile per user.
- Only users with the talent role can create one.
- Rating values must remain between 0 and 5.
- Counters and rating summaries must be maintained by trusted backend logic.

### Indexes

- Unique index: `user_id`
- Index: `specialty`
- Index: `availability`
- Index: `average_rating`

---

## 4.3 business_profiles

**Purpose:** Stores business owner information.

Table ID: `business_profiles`

| Column | Type | Required | Description |
|---|---|---|---|
| user_id | string | Yes | Owner's profile ID |
| business_name | string | Yes | Business or project name |
| business_description | string | No | Business description |
| business_category | string | No | Business category |
| business_logo_file_id | string | No | Logo storage file ID |
| city | string | Yes | Default Aden |
| district | string | No | Business district |
| completed_tasks_count | integer | Yes | Completed projects |
| created_at | datetime/string | Yes | Creation date |
| updated_at | datetime/string | Yes | Update date |

### Constraints

- One business profile per user.
- Only business owners can create one.
- Business ownership must be validated.

### Indexes

- Unique index: `user_id`
- Index: `business_category`
- Index: `city`

---

## 4.4 skills

**Purpose:** Stores available professional skills.

Table ID: `skills`

| Column | Type | Required | Description |
|---|---|---|---|
| name_en | string | Yes | English name |
| name_ar | string | Yes | Arabic name |
| category | string | Yes | Skill category |
| is_active | boolean | Yes | Available for selection |
| sort_order | integer | No | Display order |

### Example Records

| name_en | name_ar | category |
|---|---|---|
| Graphic Design | التصميم الجرافيكي | Design |
| Flutter Development | تطوير تطبيقات Flutter | Programming |
| Digital Marketing | التسويق الرقمي | Marketing |
| Content Writing | كتابة المحتوى | Writing |
| Photography | التصوير | Media |
| Video Editing | مونتاج الفيديو | Media |

### Indexes

- Unique index: `name_en`
- Index: `category`
- Index: `is_active`

Skills should be managed by trusted administrative operations, not ordinary users.

---

## 4.5 talent_skills

**Purpose:** Many-to-many relationship between talents and skills.

Table ID: `talent_skills`

| Column | Type | Required | Description |
|---|---|---|---|
| user_id | string | Yes | Talent user ID |
| skill_id | string | Yes | Skill record ID |
| created_at | datetime/string | Yes | Creation timestamp |

### Constraints

- A talent cannot add the same skill twice.
- Only the talent owner can manage their skills.
- The referenced skill must exist and be active.

### Indexes

- Unique composite index: `user_id + skill_id`
- Index: `skill_id`
- Index: `user_id`

---

## 4.6 portfolio_items

**Purpose:** Stores freelancer work samples.

Table ID: `portfolio_items`

| Column | Type | Required | Description |
|---|---|---|---|
| user_id | string | Yes | Portfolio owner |
| title | string | Yes | Project title |
| description | string | No | Project description |
| image_file_id | string | No | Storage file ID |
| external_url | string | No | External project link |
| category | string | No | Portfolio category |
| display_order | integer | No | Sorting order |
| is_public | boolean | Yes | Public visibility |
| created_at | datetime/string | Yes | Creation date |
| updated_at | datetime/string | Yes | Update date |

### Constraints

- Only the owner can create, edit, or delete portfolio items.
- Validate external URLs.
- Private items must not be publicly readable.
- Validate image ownership.

### Indexes

- Index: `user_id`
- Composite index: `user_id + is_public`

---

## 4.7 tasks

**Purpose:** Stores freelance tasks published by business owners.

Table ID: `tasks`

| Column | Type | Required | Description |
|---|---|---|---|
| business_user_id | string | Yes | Task owner |
| title | string | Yes | Task title |
| description | string | Yes | Task details |
| category | string | Yes | Task category |
| budget_type | enum/string | Yes | fixed or negotiable |
| budget_min | double | No | Minimum budget |
| budget_max | double | No | Maximum budget |
| currency | string | Yes | YER by default |
| estimated_duration | string | Yes | Expected duration |
| city | string | Yes | Aden |
| district | string | No | Target district |
| status | enum/string | Yes | Task status |
| assigned_talent_id | string | No | Assigned freelancer |
| proposals_count | integer | Yes | Proposal counter |
| deadline | datetime/string | No | Application or completion deadline, as defined by product |
| published_at | datetime/string | No | Publication time |
| created_at | datetime/string | Yes | Creation time |
| updated_at | datetime/string | Yes | Update time |

### Task Status Values

```text
draft
open
in_progress
submitted
completed
cancelled
```

### Constraints

- Only business owners can create tasks.
- Task owner cannot be changed by ordinary client updates.
- Only published tasks can receive proposals.
- Budget values cannot be negative.
- `budget_min` must not exceed `budget_max`.
- `assigned_talent_id` can only be set through a trusted acceptance operation.
- Only one freelancer can be assigned to a single-assignment task.
- Cancelled and completed tasks cannot receive new proposals.
- Task status transitions must be validated server-side.

### Indexes

- Index: `business_user_id`
- Composite index: `status + city`
- Composite index: `status + category`
- Index: `assigned_talent_id`
- Index: `created_at`
- Index: `deadline`

### Important

Use pagination when listing tasks.

Do not fetch every task in one request.

For the MVP, search and filters should rely on indexed fields and supported Appwrite query operators.

---

## 4.8 proposals

**Purpose:** Stores freelancer offers submitted to tasks.

Table ID: `proposals`

| Column | Type | Required | Description |
|---|---|---|---|
| task_id | string | Yes | Related task ID |
| talent_user_id | string | Yes | Freelancer ID |
| business_user_id | string | Yes | Task owner ID |
| proposed_price | double | Yes | Proposed amount |
| currency | string | Yes | YER by default |
| estimated_duration | string | Yes | Delivery estimate |
| message | string | Yes | Proposal message |
| status | enum/string | Yes | Proposal status |
| created_at | datetime/string | Yes | Submission time |
| updated_at | datetime/string | Yes | Last update |

### Proposal Status

```text
pending
accepted
rejected
withdrawn
```

### Constraints

- Only talents can submit proposals.
- The task must be open.
- A talent cannot submit duplicate active proposals to the same task.
- Proposed price must be positive.
- Only the task owner can accept or reject proposals.
- A freelancer can withdraw their own pending proposal.
- An accepted proposal cannot be arbitrarily reassigned.
- One task must have at most one accepted proposal.

### Indexes

- Composite index: `task_id + status`
- Index: `talent_user_id`
- Index: `business_user_id`
- Composite index: `talent_user_id + task_id`

### Critical Business Operation

Accepting a proposal must use a trusted Appwrite Function.

The function must:

1. Authenticate the caller.
2. Verify that the caller owns the task.
3. Verify that the task is open.
4. Verify that the proposal belongs to the task.
5. Verify that the proposal is pending.
6. Ensure no other proposal has already been accepted.
7. Accept the selected proposal.
8. Reject other pending proposals as appropriate.
9. Assign the talent to the task.
10. Change the task status to `in_progress`.
11. Create or initialize the appropriate conversation.
12. Return the updated result.

Prevent race conditions using the selected Appwrite version's supported transaction or concurrency-control mechanism. Do not rely on client-side checks.

---

## 4.9 conversations

**Purpose:** Represents a conversation associated with a task and its participants.

Table ID: `conversations`

| Column | Type | Required | Description |
|---|---|---|---|
| task_id | string | Yes | Related task |
| business_user_id | string | Yes | Business owner |
| talent_user_id | string | Yes | Assigned talent |
| last_message_id | string | No | Latest message ID |
| last_message_at | datetime/string | No | Latest message timestamp |
| created_at | datetime/string | Yes | Creation timestamp |
| updated_at | datetime/string | Yes | Update timestamp |

### Constraints

- A conversation must belong to a valid task.
- Only the task owner and assigned talent can participate.
- Do not create duplicate conversations for the same task.
- Conversation membership must be validated by trusted backend operations.

### Indexes

- Unique index: `task_id`
- Index: `business_user_id`
- Index: `talent_user_id`
- Index: `last_message_at`

---

## 4.10 conversation_participants

**Purpose:** Tracks conversation membership.

Table ID: `conversation_participants`

| Column | Type | Required | Description |
|---|---|---|---|
| conversation_id | string | Yes | Conversation ID |
| user_id | string | Yes | Participant ID |
| role | enum/string | Yes | talent or business_owner |
| last_read_at | datetime/string | No | Last read timestamp |
| created_at | datetime/string | Yes | Join timestamp |

### Constraints

- Only two participants are permitted for the standard MVP task conversation.
- Each participant must be authorized for the related task.
- Prevent duplicate membership.
- Users cannot add themselves to unauthorized conversations.

### Indexes

- Unique composite index: `conversation_id + user_id`
- Index: `user_id`
- Index: `conversation_id`

---

## 4.11 messages

**Purpose:** Stores messages exchanged between participants.

Table ID: `messages`

| Column | Type | Required | Description |
|---|---|---|---|
| conversation_id | string | Yes | Related conversation |
| sender_user_id | string | Yes | Message sender |
| message_type | enum/string | Yes | text or file |
| content | string | No | Message content |
| attachment_file_id | string | No | Optional attachment |
| is_deleted | boolean | Yes | Deletion status |
| created_at | datetime/string | Yes | Message timestamp |

### Message Types

```text
text
file
```

### Constraints

- Only conversation participants can send messages.
- Sender identity must match the authenticated user.
- Validate message length.
- Text messages must contain content.
- File messages must reference an authorized file.
- Never allow users to modify another user's message.
- Avoid exposing private attachments.

### Indexes

- Composite index: `conversation_id + created_at`
- Index: `sender_user_id`

### Messaging Architecture

Use Appwrite Realtime to subscribe to the appropriate message table events.

The application must:
- Load message history with pagination.
- Subscribe to new message events.
- Avoid duplicate messages.
- Sort messages by timestamp.
- Handle reconnecting.
- Dispose subscriptions when leaving the conversation.

Never treat Realtime as the permanent message store.

---

## 4.12 deliveries

**Purpose:** Stores work submitted by freelancers.

Table ID: `deliveries`

| Column | Type | Required | Description |
|---|---|---|---|
| task_id | string | Yes | Related task |
| proposal_id | string | Yes | Accepted proposal |
| talent_user_id | string | Yes | Freelancer |
| business_user_id | string | Yes | Task owner |
| description | string | Yes | Delivery description |
| external_url | string | No | External delivery link |
| status | enum/string | Yes | Delivery status |
| revision_note | string | No | Revision feedback |
| reviewed_at | datetime/string | No | Review timestamp |
| created_at | datetime/string | Yes | Submission timestamp |
| updated_at | datetime/string | Yes | Update timestamp |

### Delivery Status

```text
pending_review
approved
revision_requested
```

### Constraints

- Only the assigned talent can submit delivery.
- Task must be in progress or in an allowed resubmission state.
- Only the business owner can approve or request revision.
- A delivery must belong to the accepted proposal.
- File attachments must be stored in the private delivery bucket.
- A task cannot be completed without an approved delivery.

### Indexes

- Index: `task_id`
- Index: `proposal_id`
- Index: `talent_user_id`
- Composite index: `business_user_id + status`

### Delivery Workflow

```text
Task In Progress
      ↓
Talent Submits Delivery
      ↓
Pending Review
      ↓
Business Owner Reviews
      ↓
Approved OR Revision Requested
      ↓
Task Completed (if approved)
```

For the MVP, support multiple delivery attempts if revisions are requested. Each submission should be preserved as a separate record rather than overwriting previous delivery history.

---

## 4.13 reviews

**Purpose:** Stores ratings and feedback after task completion.

Table ID: `reviews`

| Column | Type | Required | Description |
|---|---|---|---|
| task_id | string | Yes | Completed task |
| reviewer_user_id | string | Yes | Person submitting review |
| reviewee_user_id | string | Yes | Person being reviewed |
| rating | integer | Yes | Rating from 1 to 5 |
| comment | string | No | Written feedback |
| created_at | datetime/string | Yes | Review timestamp |

### Constraints

- Only participants in the completed task can submit reviews.
- A user cannot review themselves.
- One review per reviewer per task.
- Rating must be between 1 and 5.
- Reviews must not be editable after submission unless a controlled moderation process is implemented.
- Only completed tasks qualify.

### Indexes

- Unique composite index: `task_id + reviewer_user_id`
- Index: `reviewee_user_id`
- Index: `created_at`

### Review Rules

Both participants may review each other:

- Business owner reviews talent.
- Talent reviews business owner.

Rating aggregates should be maintained by trusted backend logic.

---

# 5. Storage Architecture

## 5.1 Storage Buckets

Create the following Appwrite Storage buckets:

| Bucket ID | Purpose | Access |
|---|---|---|
| profile-avatars | Profile pictures | Publicly readable, owner-managed |
| portfolio-files | Portfolio images and samples | Publicly readable only for public items |
| delivery-attachments | Final delivery files | Private, authorized participants only |
| business-logos | Business logos | Publicly readable, owner-managed |

Use the minimum permissions required.

## 5.2 File Validation

Recommended MVP limits:

| File Type | Maximum Size |
|---|---|
| Avatar | 5 MB |
| Portfolio image | 10 MB |
| Delivery attachment | 20 MB |
| Business logo | 5 MB |

Allowed image formats:

```text
jpg
jpeg
png
webp
```

Allowed delivery formats should be explicitly configured, for example:

```text
pdf
jpg
jpeg
png
webp
zip
```

Do not allow arbitrary file extensions.

Validate file type, size, and ownership on trusted server-side operations.

Never trust the client-provided MIME type alone.

## 5.3 File Naming

Use unique Appwrite file IDs.

Store file IDs in database attributes.

Do not store temporary download URLs as permanent database references.

Generate or request authenticated file access when needed.

---

# 6. Permission Architecture

Security is mandatory.

Use Appwrite permissions and role/resource validation.

## 6.1 Permission Principles

- Apply least privilege.
- Avoid broad collection-level write permissions.
- Enable the appropriate document/row security controls.
- Use authenticated user identity.
- Validate ownership server-side.
- Never trust client-supplied user IDs.
- Never expose administrative API keys.
- Use trusted Functions for sensitive operations.

## 6.2 Permission Matrix

| Resource | Talent | Business Owner | Unauthenticated |
|---|---|---|---|
| Public profiles | Read | Read | Read permitted public fields |
| Own profile | Read/Update | Read/Update | No |
| Talent profiles | Read public | Read public | Read public |
| Business profiles | Read public | Read public | Read public |
| Skills | Read | Read | Read |
| Own portfolio | Full owner access | N/A | Read public items |
| Tasks | Read open tasks | Read open tasks | No |
| Own tasks | N/A | Read/Update | No |
| Own proposals | Read/Create | N/A | No |
| Proposals on own tasks | N/A | Read/Manage | No |
| Conversations | Participant access | Participant access | No |
| Messages | Participant access | Participant access | No |
| Deliveries | Assigned participant | Assigned participant | No |
| Reviews | Read public/eligible | Read public/eligible | Read public |

Important: This matrix describes application authorization, not a recommendation to grant broad table permissions. Implement exact resource permissions using the selected Appwrite API's supported access-control features.

## 6.3 Privileged Operations

The following operations must be performed through trusted Appwrite Functions:

- Accept proposal.
- Assign freelancer.
- Reject competing proposals.
- Create authorized conversation membership.
- Approve delivery.
- Request revision.
- Complete task.
- Create reviews.
- Update rating aggregates.
- Change privileged account roles.

The Function must verify caller identity and resource ownership.

---

# 7. Appwrite Functions Architecture

Recommended Functions:

| Function ID | Responsibility |
|---|---|
| accept-proposal | Accept proposal and assign freelancer |
| manage-delivery | Approve or request revision |
| complete-task | Complete task after approval |
| submit-review | Validate and create review |
| update-user-role | Manage privileged role changes |
| manage-conversation | Create and validate participants |
| update-profile-stats | Maintain trusted rating and task counters |

## Function Rules

Every Function must:

1. Authenticate the caller.
2. Validate input.
3. Verify resource ownership.
4. Check user role.
5. Validate business status.
6. Enforce authorization.
7. Perform necessary database operations.
8. Return structured results.
9. Handle failures safely.
10. Be resistant to duplicate requests.

Never trust role values or owner IDs supplied by the Flutter client.

Use server-side configuration and least-privilege API keys.

---

# 8. Search and Query Strategy

The MVP needs simple and efficient search.

## 8.1 Task Discovery

Supported filters:

- Category.
- Budget range.
- City.
- District.
- Task status.
- Publication date.

Default filters:

```text
city = Aden
status = open
```

## 8.2 Talent Discovery

Supported filters:

- Specialty.
- Skills.
- Availability.
- Rating.

Only display publicly accessible talent information.

## 8.3 Pagination

Use cursor-based pagination where supported by the chosen Appwrite API.

Rules:

- Default page size: 20.
- Maximum page size: 50.
- Never load the complete database.
- Preserve sorting consistency.
- Handle empty results.
- Handle deleted records.
- Avoid unnecessary repeated requests.

## 8.4 Search Limitations

Do not assume Appwrite supports arbitrary full-text search across every attribute.

Use supported search operators and indexes.

If advanced full-text or Arabic search is required later, introduce a dedicated search service only when the MVP needs it.

---

# 9. Realtime Architecture

Use Appwrite Realtime for:

1. New messages.
2. Conversation updates.
3. Proposal status updates.
4. Task status changes.
5. Delivery status changes.

## Subscription Rules

- Subscribe only to necessary resources.
- Subscribe only after authentication.
- Validate permissions for every subscribed resource.
- Avoid global subscriptions.
- Dispose subscriptions when leaving a feature.
- Handle duplicate events.
- Refresh data when an event is missed.
- Use database records as the source of truth.

---

# 10. Data Integrity and Business Rules

These rules must always be enforced.

## 10.1 User Roles

A profile has one primary role:

```text
talent
business_owner
```

Do not allow users to change roles directly through ordinary profile updates.

If multi-role accounts are introduced later, update the authorization architecture explicitly.

## 10.2 Task Ownership

A task belongs to exactly one business owner.

Its owner cannot be changed through ordinary client updates.

## 10.3 Proposal Uniqueness

Prevent duplicate active proposals from the same freelancer for the same task.

Use a unique constraint or trusted backend validation with appropriate concurrency protection.

## 10.4 Task Assignment

A task can have only one assigned freelancer in the MVP.

Proposal acceptance must prevent concurrent assignments.

## 10.5 Delivery Approval

A task becomes completed only after its assigned freelancer's delivery has been approved by the business owner.

## 10.6 Reviews

Reviews can only be submitted after task completion.

Prevent duplicate reviews for the same reviewer and task.

## 10.7 Deletion

Avoid hard deletion of business records.

For the MVP:

- Prefer account deactivation.
- Preserve completed tasks.
- Preserve financial or contractual history if introduced later.
- Avoid deleting messages needed for dispute or moderation records.
- Define a controlled process for personal data deletion.

---

# 11. Database Migrations and Environment Management

Use version-controlled database configuration and deployment scripts.

Recommended structure:

```text
appwrite/
├── config/
│   ├── database.json
│   ├── tables/
│   ├── indexes/
│   ├── permissions/
│   └── buckets/
│
├── functions/
│   ├── accept-proposal/
│   ├── manage-delivery/
│   ├── complete-task/
│   ├── submit-review/
│   ├── manage-conversation/
│   └── update-profile-stats/
│
└── README.md
```

Rules:

- Keep schema changes version-controlled.
- Document every schema modification.
- Test migrations in development first.
- Never modify production schema without updating deployment configuration.
- Keep development, staging, and production environments separate.
- Never use production credentials in local development.
- Verify permissions after every deployment.

Use Appwrite CLI or supported deployment tooling for repeatable deployments.

---

# 12. Security Checklist

Before deploying any database feature, verify:

- [ ] Authentication is required where appropriate.
- [ ] Resource ownership is validated.
- [ ] Table and row permissions are correctly configured.
- [ ] No public write permissions exist unintentionally.
- [ ] Sensitive fields are not publicly exposed.
- [ ] Private attachments require authorization.
- [ ] Functions validate caller identity.
- [ ] Functions do not trust client-supplied roles.
- [ ] Duplicate records are prevented.
- [ ] Critical status transitions are server-validated.
- [ ] API keys are never exposed to Flutter.
- [ ] Errors do not leak sensitive backend information.
- [ ] Pagination is implemented.
- [ ] Realtime subscriptions are restricted.
- [ ] Unauthorized access is tested using multiple accounts.

---

# 13. Flutter Integration Rules

Follow Feature-First Clean Architecture.

## Data Layer

Each feature should have its own remote data source.

Example:

```text
features/
└── tasks/
    ├── data/
    │   ├── datasources/
    │   │   └── tasks_remote_datasource.dart
    │   ├── models/
    │   │   └── task_model.dart
    │   └── repositories/
    │       └── tasks_repository_impl.dart
    │
    ├── domain/
    │   ├── entities/
    │   │   └── task.dart
    │   ├── repositories/
    │   │   └── tasks_repository.dart
    │   └── usecases/
    │       ├── get_tasks.dart
    │       ├── create_task.dart
    │       └── update_task.dart
    │
    └── presentation/
        ├── cubit/
        ├── pages/
        └── widgets/
```

## Integration Rules

1. Never access Appwrite directly from widgets.
2. Never access Appwrite directly from Cubits.
3. All Appwrite queries belong in remote data sources.
4. Repositories must implement domain contracts.
5. Convert Appwrite exceptions into application failures.
6. Map database models into domain entities.
7. Never expose Appwrite SDK models directly to domain logic.
8. Use dependency injection.
9. Use pagination.
10. Handle network failures.

---

# 14. MVP Implementation Priority

Build the database incrementally.

## Phase 1 — Foundation

Create:

- profiles
- talent_profiles
- business_profiles
- skills
- talent_skills
- portfolio_items

Implement:
- Authentication.
- Role selection.
- Profile creation.
- Profile editing.
- Skill selection.
- Portfolio management.

## Phase 2 — Marketplace

Create:

- tasks
- proposals

Implement:
- Task publishing.
- Task browsing.
- Task filtering.
- Proposal submission.
- Proposal acceptance.

## Phase 3 — Communication

Create:

- conversations
- conversation_participants
- messages

Implement:
- Conversation creation.
- Participant validation.
- Realtime messaging.
- Message history.

## Phase 4 — Work Completion

Create:

- deliveries
- reviews

Implement:
- Delivery submission.
- File uploads.
- Delivery approval.
- Revision requests.
- Task completion.
- Reviews and ratings.

---

# 15. AI Coding Agent Instructions

These instructions are mandatory.

Before modifying the database:

1. Read this DATABASE.md.
2. Inspect the existing Appwrite database.
3. Check existing table and column IDs.
4. Check indexes.
5. Check permissions.
6. Check storage bucket configuration.
7. Check existing Functions.
8. Identify the minimum required changes.

Never:

- Invent database columns.
- Rename fields without updating all dependencies.
- Remove indexes without checking their purpose.
- Grant public access to private resources.
- Disable permissions to fix integration errors.
- Expose server API keys.
- Create duplicate tables.
- Perform unreviewed production migrations.
- Assume Appwrite supports SQL foreign keys or automatic transactions.
- Use client-side validation as the only authorization mechanism.

When implementing a new feature:

1. Define the database requirements.
2. Update this document.
3. Create or update the schema.
4. Configure indexes.
5. Configure permissions.
6. Implement trusted Functions if needed.
7. Implement the Flutter data source.
8. Implement repository contracts and implementations.
9. Implement use cases.
10. Implement Cubit and UI.
11. Add tests.
12. Verify authorization using multiple accounts.

---

# 16. Definition of Done

The database implementation is complete when:

- [ ] All required tables exist.
- [ ] All required attributes exist.
- [ ] Attribute constraints are configured.
- [ ] Indexes are configured.
- [ ] Relationships are documented.
- [ ] Ownership permissions are tested.
- [ ] Storage buckets are configured.
- [ ] Private file access is tested.
- [ ] Realtime subscriptions work.
- [ ] Trusted Functions are deployed.
- [ ] Critical business rules are enforced server-side.
- [ ] Pagination works.
- [ ] Unauthorized access is rejected.
- [ ] Flutter integration is complete.
- [ ] Development and production configurations are separated.
- [ ] Database documentation matches the deployed schema.

---

# 17. Final Architecture Principles

1. Appwrite is the single backend platform.
2. Flutter never owns security-critical business decisions.
3. Every user owns their own private resources.
4. Every sensitive operation is validated server-side.
5. Database permissions follow least privilege.
6. Private files remain private.
7. Realtime is used for communication, not data persistence.
8. Database changes are version-controlled.
9. Relationships are validated explicitly.
10. The MVP stays simple and maintainable.

**Final Goal:** Build a secure, reliable, and scalable marketplace that allows talents and business owners in Aden to discover opportunities, collaborate, deliver work, and build trust.

---

# 18. AI Work Assistant Tables (implemented)

The AI assistant uses four additional tables in `aden_marketplace`. All rows are
owner-scoped in the Flutter client with `read("user:<id>")`,
`update("user:<id>")`, `delete("user:<id>")`.

## 18.1 ai_conversations

- `user_id` (string 64, required)
- `task_id` (string 64, optional)
- `assistant_type` (enum: `data_entry`, `brand_identity`, `content_writing`,
  `marketing`, `programming`, `general`, required)
- `title` (string 120, required)
- `created_at`, `updated_at` (datetime, required)
- Index: `idx_user_updated` (`user_id` asc, `updated_at` desc)

## 18.2 ai_messages

- `conversation_id` (string 64, required)
- `user_id` (string 64, required)
- `role` (enum: `user`, `assistant`, `system`, required)
- `content` (string 8000, optional)
- `attachment_file_ids` (string 64 array, optional)
- `created_at` (datetime, required)
- Index: `idx_conversation_created` (`conversation_id` asc, `created_at` asc)

## 18.3 ai_generated_files

- `user_id` (string 64, required)
- `conversation_id` (string 64, required)
- `task_id` (string 64, optional)
- `file_id` (string 64, required)
- `file_name` (string 160, required)
- `file_type` (string 80, required)
- `created_at` (datetime, required)
- Index: `idx_user_conversation` (`user_id` asc, `conversation_id` asc)

## 18.4 ai_usage

- `user_id` (string 64, required)
- `conversation_id` (string 64, optional)
- `model` (string 80, required)
- `input_tokens`, `output_tokens` (integer, optional)
- `estimated_cost` (double, optional)
- `status` (string 40, required)
- `created_at` (datetime, required)
- Index: `idx_user_created` (`user_id` asc, `created_at` desc)

## 18.5 Trusted Functions

`ai-chat` (Node 22) is the only path to Gemini. It verifies the caller owns the
conversation, treats `ai_conversations.task_id` as authoritative, verifies task
authorization when `task_id` is present, loads prior turns from `ai_messages`,
validates attachment permissions/extension/size/type, reserves a pending
`ai_usage` row before the Gemini call (fail closed), and marks it completed or
failed afterwards. Secrets live in the function environment; see
`appwrite-functions/ai-chat/README.md`.

`ai-tools` (Node 22) is the second trusted function. With
`action: 'generateFile'` it converts an assistant response into a `csv`, `txt`,
`md`, or `json` file, stores it with owner-only permissions, and creates the
`ai_generated_files` row. With `action: 'deleteConversation'` it is the trusted
cascade delete for a conversation: it removes messages, attachment files,
generated files/rows, and the conversation row, while keeping `ai_usage` rows so
the quota cannot be reset by deleting a conversation. `ai-tools` needs
`rows.read`, `rows.write`, `files.read`, and `files.write` function scopes.