
# Final Flutter Architecture Plan

Use this document as the architectural standard for a serious production Flutter application.

**Architecture position**
```text
Feature-first
Clean Architecture
MVVM using BLoC/Cubit
Offline-first
Repository pattern
Use cases / application layer
DTO / LocalModel / Entity separation
Sync queue
Strict dependency boundaries
Testable structure
```

Flutter’s official architecture guide recommends separating apps into views, view models, repositories, and services. It also explains that complex apps can add a domain/use-case layer between UI and data. [1]

---
1. Final Folder Structure
```text
lib/
│
├── main.dart
├── bootstrap.dart
│
├── app/
│   ├── app.dart
│   ├── di/
│   │   ├── app_injector.dart
│   │   └── feature_modules.dart
│   │
│   ├── router/
│   │   ├── app_router.dart
│   │   ├── route_names.dart
│   │   └── route_guards.dart
│   │
│   ├── theme/
│   │   ├── app_theme.dart
│   │   ├── app_colors.dart
│   │   ├── app_text_styles.dart
│   │   └── app_spacing.dart
│   │
│   └── localization/
│       ├── app_localizations.dart
│       └── locale_cubit.dart
│
├── core/
│   ├── config/
│   │   ├── app_config.dart
│   │   ├── environment.dart
│   │   └── flavor.dart
│   │
│   ├── di/
│   │   ├── injector.dart
│   │   └── core_module.dart
│   │
│   ├── error/
│   │   ├── app_exception.dart
│   │   └── error_mapper.dart
│   │
│   ├── network/
│   │   ├── api_client.dart
│   │   ├── network_exception.dart
│   │   ├── interceptors/
│   │   │   ├── auth_interceptor.dart
│   │   │   ├── logging_interceptor.dart
│   │   │   └── retry_interceptor.dart
│   │   └── retry/
│   │       └── retry_policy.dart
│   │
│   ├── persistence/
│   │   ├── database/
│   │   │   ├── app_database.dart
│   │   │   ├── database_tables.dart
│   │   │   └── migrations/
│   │   │       ├── migration_v1.dart
│   │   │       └── migration_v2.dart
│   │   │
│   │   └── storage/
│   │       ├── secure_storage_service.dart
│   │       ├── local_storage_service.dart
│   │       └── cache_storage_service.dart
│   │
│   ├── platform/
│   │   ├── network_status_observer.dart
│   │   ├── permission_service.dart
│   │   ├── notification_service.dart
│   │   ├── location_service.dart
│   │   └── file_picker_service.dart
│   │
│   ├── sync/
│   │   ├── sync_manager.dart
│   │   ├── sync_queue.dart
│   │   ├── sync_task.dart
│   │   ├── sync_task_status.dart
│   │   ├── sync_operation.dart
│   │   ├── sync_handler.dart
│   │   ├── conflict_resolver.dart
│   │   └── sync_scheduler.dart
│   │
│   ├── logging/
│   │   ├── logger.dart
│   │   ├── analytics_service.dart
│   │   └── crash_reporting_service.dart
│   │
│   └── utils/
│       ├── date_time_utils.dart
│       ├── debouncer.dart
│       └── extensions/
│           ├── context_extensions.dart
│           ├── string_extensions.dart
│           └── date_extensions.dart
│
├── shared/
│   ├── domain/
│   │   ├── error/
│   │   │   ├── failure.dart
│   │   │   └── failure_code.dart
│   │   │
│   │   ├── result/
│   │   │   ├── result.dart
│   │   │   └── unit.dart
│   │   │
│   │   ├── value_objects/
│   │   │   ├── money.dart
│   │   │   ├── phone_number.dart
│   │   │   ├── email_address.dart
│   │   │   └── percentage.dart
│   │   │
│   │   └── enums/
│   │       ├── app_status.dart
│   │       ├── entity_sync_status.dart
│   │       └── user_role.dart
│   │
│   ├── ui/
│   │   ├── widgets/
│   │   │   ├── app_button.dart
│   │   │   ├── app_text_field.dart
│   │   │   ├── app_loader.dart
│   │   │   ├── app_error_view.dart
│   │   │   ├── empty_state_view.dart
│   │   │   └── offline_banner.dart
│   │   │
│   │   └── layouts/
│   │       ├── app_scaffold.dart
│   │       └── responsive_layout.dart
│   │
│   ├── validators/
│   │   ├── phone_validator.dart
│   │   ├── email_validator.dart
│   │   └── password_validator.dart
│   │
│   └── models/
│       ├── pagination.dart
│       ├── paginated_response.dart
│       └── sort_order.dart
│
└── features/
    ├── auth/
    │   ├── auth_module.dart
    │   │
    │   ├── domain/
    │   │   ├── entities/
    │   │   │   ├── user.dart
    │   │   │   └── auth_session.dart
    │   │   │
    │   │   ├── value_objects/
    │   │   │   └── otp_code.dart
    │   │   │
    │   │   └── repositories/
    │   │       └── auth_repository.dart
    │   │
    │   ├── application/
    │   │   └── use_cases/
    │   │       ├── request_otp_use_case.dart
    │   │       ├── verify_otp_use_case.dart
    │   │       ├── restore_session_use_case.dart
    │   │       └── logout_user_use_case.dart
    │   │
    │   ├── data/
    │   │   ├── datasources/
    │   │   │   ├── auth_remote_datasource.dart
    │   │   │   └── auth_local_datasource.dart
    │   │   │
    │   │   ├── dtos/
    │   │   │   ├── login_request_dto.dart
    │   │   │   ├── otp_request_dto.dart
    │   │   │   └── auth_response_dto.dart
    │   │   │
    │   │   ├── local_models/
    │   │   │   └── auth_session_local_model.dart
    │   │   │
    │   │   ├── mappers/
    │   │   │   └── auth_mapper.dart
    │   │   │
    │   │   └── repositories/
    │   │       └── auth_repository_impl.dart
    │   │
    │   └── presentation/
    │       ├── bloc/
    │       │   ├── auth_bloc.dart
    │       │   ├── auth_event.dart
    │       │   └── auth_state.dart
    │       │
    │       ├── pages/
    │       │   ├── splash_page.dart
    │       │   ├── login_page.dart
    │       │   └── otp_page.dart
    │       │
    │       └── widgets/
    │           ├── phone_input.dart
    │           └── otp_input.dart
    │
    ├── products/
    │   ├── products_module.dart
    │   ├── domain/
    │   ├── application/
    │   ├── data/
    │   └── presentation/
    │
    ├── estimates/
    │   ├── estimates_module.dart
    │   ├── domain/
    │   ├── application/
    │   ├── data/
    │   └── presentation/
    │
    ├── orders/
    │   ├── orders_module.dart
    │   ├── domain/
    │   ├── application/
    │   ├── data/
    │   └── presentation/
    │
    └── profile/
        ├── profile_module.dart
        ├── domain/
        ├── application/
        ├── data/
        └── presentation/
```
---
2. Layer Meaning
`app/`
Use `app/` for application-level Flutter setup.
Put here:
```text
MaterialApp
routing
theme
localization
route guards
app shell
```
Do not put feature business logic here.
Route Guard Rule
```text
Route guards may check auth or session state.
Route guards must not call APIs directly.
Route guards should prefer an app-level AuthSessionReader or AuthSessionController.
If using AuthRepository, depend only on a small session-reading abstraction rather than the full authentication repository.
Route guards should not depend on feature presentation BLoCs or remote datasources.
```
Good:
```text
app/router/app_router.dart
app/theme/app_theme.dart
```
Bad:
```text
app/auth_service.dart
app/product_repository.dart
```
---
`core/`
Use `core/` for technical infrastructure.
Put here:
```text
API client
database setup
secure storage
network status observer
permissions
notifications
logging
crash reporting
dependency injection
sync engine
global error handling
```
Rule:
```text
core must not depend on features
```
Good:
```text
core/network/api_client.dart
core/persistence/database/app_database.dart
core/platform/network_status_observer.dart
```
Bad:
```text
core/services/auth_service.dart
core/services/product_service.dart
core/services/order_service.dart
```
Feature-specific logic must stay inside the feature.
Composition Root Rule
```text
core/di registers core dependencies only.
app/di or bootstrap.dart acts as the composition root and may register feature modules.
Do not let core/di import feature modules directly.
```
---
`shared/`
Use `shared/` for reusable code that is not specific to one feature.
Split shared into two parts:
```text
shared/domain/ = reusable pure Dart domain objects
shared/ui/     = reusable UI widgets/layouts
```
Use shared/domain for cross-feature foundation types such as:
```text
Result
Unit
Failure
FailureCode
Money
EmailAddress
EntitySyncStatus
```
Good:
```text
shared/domain/result/result.dart
shared/domain/error/failure.dart
shared/domain/value_objects/money.dart
shared/domain/value_objects/email_address.dart
shared/ui/widgets/app_button.dart
```
Bad:
```text
shared/models/product_model.dart
shared/widgets/auth_otp_button.dart
shared/order_business_logic.dart
```
Shared Module Rule
```text
Shared code is for genuinely cross-feature code only.
shared/domain and shared/ui must not depend on feature modules.
Do not use shared/ as a dumping ground for code that simply lacks an obvious owner.
If a shared component becomes large, highly stateful, or business-specific, move it back into a feature or extract it into a dedicated package.
```
Value Objects vs Validators
Keep domain validation and UI validation separate.
```text
Value Object = domain validation and safe object creation
Validator    = UI/form validation message
```
Example domain value object usage:
```dart
final email = EmailAddress.create(input);
```
This belongs in:
```text
shared/domain/value_objects/email_address.dart
```
Example UI validator usage:
```dart
String? validateEmailInput(String? value) {
  if (value == null || value.isEmpty) {
    return 'Email is required';
  }

  if (!EmailAddress.isValid(value)) {
    return 'Enter a valid email';
  }

  return null;
}
```
This belongs in:
```text
shared/validators/email_validator.dart
```
---
3. Feature Layer Rules
Each big feature should have:
```text
features/feature_name/
├── domain/
├── application/
├── data/
└── presentation/
```
Example:
```text
features/estimates/
├── domain/
├── application/
├── data/
└── presentation/
```
This gives you clean separation between business rules, app actions, data access, and UI.
---
4. Domain Layer
```text
domain/
├── entities/
├── value_objects/
└── repositories/
```
Domain contains:
```text
entities
feature-specific value objects
repository contracts/interfaces
pure business rules
```
Domain does not contain use cases in this final version. Use cases belong to the `application/` layer.
Domain must not import:
```text
Flutter
Dio
database
SharedPreferences
BLoC
BuildContext
JSON DTOs
API response models
local database models
```
Example entity:
```dart
class Estimate {
  final String id;
  final String customerId;
  final List<EstimateItem> items;
  final Money subtotal;
  final Money discountAmount;
  final Money taxAmount;
  final Money grandTotal;
  final EntitySyncStatus syncStatus;

  const Estimate({
    required this.id,
    required this.customerId,
    required this.items,
    required this.subtotal,
    required this.discountAmount,
    required this.taxAmount,
    required this.grandTotal,
    required this.syncStatus,
  });
}
```
Money Rule
```text
Never use double for currency.
Preferred options:
- integer minor units, for example paisa or cents
- Decimal for high-precision decimal arithmetic

Use intl or NumberFormat only for display formatting, not business calculation.
Dart extension types may be used as an optimization wrapper, but they are optional and should not replace clear domain validation.
All estimate, order, invoice, discount, tax, delivery, and payment amounts must use Money.
Do not use int, double, or num directly in entities for business money values.
```
Example repository contract:
```dart
abstract class EstimateRepository {
  Stream<List<Estimate>> watchEstimates();

  Future<Estimate?> getEstimateById(String id);

  Future<Result<Unit>> saveOfflineFirst(Estimate estimate);

  Future<Result<Unit>> deleteOfflineFirst(String id);

  Future<Result<Unit>> refreshEstimates();
}
```
Rule:
```text
Repository interface lives in domain.
Repository implementation lives in data.
Repository creates pending sync tasks.
SyncManager processes pending sync tasks.
Repository should not own queue processing unless it is acting as a feature sync handler.
```
---
5. Application Layer
```text
application/
└── use_cases/
```
Application layer contains use cases/interactors.
Use a use case when an action has:
```text
validation
calculation
multiple repositories
offline save
sync queue
permission check
role check
transaction logic
complex error handling
reuse in multiple screens
```
Flutter’s architecture guide describes use cases/interactors as useful when app logic becomes complex and reusable between UI and data layers. [1]
Good use case:
```dart
class CreateEstimateUseCase {
  final EstimateRepository estimateRepository;
  final CustomerRepository customerRepository;

  CreateEstimateUseCase({
    required this.estimateRepository,
    required this.customerRepository,
  });

  Future<Result<Estimate>> call(CreateEstimateParams params) async {
    final customer = await customerRepository.getCustomerById(
      params.customerId,
    );

    if (customer == null) {
      return Result.failure(
        const NotFoundFailure(
          code: FailureCode.customerNotFound,
        ),
      );
    }

    if (params.items.isEmpty) {
      return Result.failure(
        const ValidationFailure(
          code: FailureCode.estimateMustContainItems,
        ),
      );
    }

    final subtotal = params.items.fold<Money>(
      Money.zero(),
      (total, item) => total + item.total,
    );

    final discountAmount = subtotal.percentage(params.discountPercent);
    final taxableAmount = subtotal - discountAmount;
    final taxAmount = taxableAmount.percentage(params.taxPercent);
    final grandTotal = taxableAmount + taxAmount;

    final estimate = Estimate(
      id: params.id,
      customerId: params.customerId,
      items: params.items,
      subtotal: subtotal,
      discountAmount: discountAmount,
      taxAmount: taxAmount,
      grandTotal: grandTotal,
      syncStatus: EntitySyncStatus.pendingCreate,
    );

    final saveResult = await estimateRepository.saveOfflineFirst(estimate);

    return saveResult.when(
      success: (_) => Result.success(estimate),
      failure: Result.failure,
    );
  }
}
```
Avoid useless use cases:
```dart
class GetProductsUseCase {
  final ProductRepository repository;

  GetProductsUseCase(this.repository);

  Future<List<Product>> call() {
    return repository.getProducts();
  }
}
```
This adds no value unless you need validation, transformation, permissions, reuse, stable application boundaries, or easier testing.
Use Case Consistency Rule
```text
Avoid use cases that are only meaningless pass-through wrappers.
However, allow thin use cases when they define a stable application action, improve testing, enforce permissions, add logging, or keep presentation independent of repositories.
```
---
Result Type Rule
Use a compiler-enforced `Result` type for use cases and repository methods that can fail.
Good options:
```text
custom Result union with Freezed
fpdart Either<Failure, T>
dartz Either<Failure, T>
sealed Result<T> type
```
Rule:
```text
Result, Unit, Failure, and FailureCode are domain-facing foundation types and should live in shared/domain or a dedicated foundation package, not in technical core/.
Never return raw exceptions from use cases.
Never let the UI ignore failure states silently.
Make success and failure handling explicit at compile time.
Repository and use case layers return Failure codes, not final UI strings.
Presentation maps Failure codes to localized text.
Do not hardcode user-facing messages inside domain, application, or data layers.
```
For commands that return no data, prefer `Result<Unit>` instead of spreading `Result.success(null)` everywhere.
Example:
```dart
class Unit {
  const Unit();
}

const unit = Unit();

Future<Result<Unit>> refreshProducts() async {
  try {
    final remoteProducts = await remote.getProducts();

    await local.upsertProducts(
      remoteProducts.map((dto) => dto.toLocalModel()).toList(),
    );

    return const Result.success(unit);
  } catch (e, stackTrace) {
    logger.error('Product refresh failed', e, stackTrace);

    return Result.failure(
      ErrorMapper.toFailure(e),
    );
  }
}
```
Localization Rule
```dart
return Result.failure(
  const NetworkFailure(
    code: FailureCode.productsRefreshFailed,
  ),
);
```
UI example:
```dart
final message = context.l10n.failureMessage(failure.code);
```
Failure Ownership Rule
```text
BLoC state should store FailureCode values, not final localized messages.
Widgets convert FailureCode into localized user-facing text.
Keep final copy and translation lookup in presentation.
```
Recommended location for localized failure copy:
```text
app/localization/
or shared/ui/localization/ if you centralize reusable UI translations there
```
---
6. Data Layer
```text
data/
├── datasources/
├── dtos/
├── local_models/
├── mappers/
└── repositories/
```
Data layer handles:
```text
API calls
database calls
cache
local storage
DTO parsing
local model mapping
repository implementation
offline-first persistence
```
Flutter’s offline-first guide says repositories should combine local and remote data sources and act as the single access point independent of connectivity state. [2]
Feature Service Placement Rule
```text
Feature-specific third-party SDK wrappers belong in the feature data layer.

Examples:
features/payments/data/services/payment_gateway_service.dart
features/products/data/services/barcode_scanner_service.dart

Shared technical wrappers belong in core/platform only when they are generic and reusable across features.
```
---
Remote Datasource
Remote datasource only talks to API.
```dart
class ProductRemoteDataSource {
  final ApiClient apiClient;

  ProductRemoteDataSource(this.apiClient);

  Future<List<ProductResponseDto>> getProducts() async {
    final response = await apiClient.get('/products');

    return (response.data as List)
        .map((json) => ProductResponseDto.fromJson(json))
        .toList();
  }
}
```
Remote datasource should not contain:
```text
BLoC
BuildContext
UI logic
business calculation
navigation
snackbar
database logic
```
---
Local Datasource
Local datasource only talks to local database/cache/storage.
```dart
class ProductLocalDataSource {
  final AppDatabase database;

  ProductLocalDataSource(this.database);

  Stream<List<ProductLocalModel>> watchProducts() {
    return database.watchProducts();
  }

  Future<void> upsertProducts(List<ProductLocalModel> products) {
    return database.upsertProducts(products);
  }

  Future<void> markPendingCreate(ProductLocalModel product) {
    return database.markProductPendingCreate(product);
  }
}
```
---
DTO vs Local Model vs Entity
Use three separate shapes:
```text
DTO        = API shape
LocalModel = database/cache shape
Entity     = business shape
```
Remote-backed features use four separate contracts:
```text
DTO          = API request/response shape
LocalModel   = local database/cache shape
Entity       = business shape
RemoteSchema = backend table/collection shape
```
Example:
```text
ProductResponseDto
CreateProductRequestDto
ProductLocalModel
Product
```
Rules:
```text
DTO is not Entity.
LocalModel is not Entity.
Entity is not JSON.
Entity should not know API/database.
The app must not infer RemoteSchema from Entity.
RemoteSchema must be documented and versioned outside lib/ under a backend-owned location.
Every syncable feature must document the mapping between DTO, LocalModel, Entity, and RemoteSchema.
```
---
7. Repository Rules
Repository implementation lives in `data`.
```text
features/products/domain/repositories/product_repository.dart
features/products/data/repositories/product_repository_impl.dart
```
Repository should:
```text
combine local + remote data
map DTOs/local models to entities
expose local streams
save remote result into local database
write local changes first
enqueue sync tasks
map exceptions to failures
```
Repository should not:
```text
show snackbar
navigate screens
access BuildContext
format UI labels
hold page-specific state
contain large business calculations
```
Example repository refresh:
```dart
class ProductRepositoryImpl implements ProductRepository {
  final ProductLocalDataSource local;
  final ProductRemoteDataSource remote;
  final Logger logger;

  ProductRepositoryImpl({
    required this.local,
    required this.remote,
    required this.logger,
  });

  @override
  Stream<List<Product>> watchProducts() {
    return local.watchProducts().map(
      (models) => models.map((model) => model.toEntity()).toList(),
    );
  }

  @override
  Future<Result<Unit>> refreshProducts() async {
    try {
      final remoteProducts = await remote.getProducts();

      final localProducts = remoteProducts
          .map((dto) => dto.toLocalModel())
          .toList();

      await local.upsertProducts(localProducts);

      return const Result.success(unit);
    } on NetworkException catch (e) {
      logger.debug('Product refresh skipped: ${e.message}');

      return Result.failure(
        const NetworkFailure(
          code: FailureCode.productsRefreshFailed,
        ),
      );
    } on UnauthorizedException {
      return Result.failure(
        const AuthFailure(
          code: FailureCode.sessionExpired,
        ),
      );
    } catch (e, stackTrace) {
      logger.error('Product refresh failed', e, stackTrace);

      return Result.failure(
        const UnknownFailure(
          code: FailureCode.unknown,
        ),
      );
    }
  }
}
```
Mapper Maintenance Rule
```text
DTO, LocalModel, and Entity separation is intentional and should not be collapsed.
Accept the maintenance cost explicitly.
Use freezed and json_serializable for DTOs and LocalModels.
Keep mapper tests mandatory for every syncable feature.
Add lint or CI checks so mapper changes cannot drift silently from schemas.
```
Large Stream Mapping Rule
```text
For very large local streams, do not assume model-to-entity mapping is free.
If mapping thousands of records per emission causes jank, move the transform off the UI thread with Isolate.run() or an equivalent worker strategy.
Use Isolate.run only after profiling proves large stream mapping causes jank.
When using Isolate.run for large datasets, avoid repeatedly copying massive raw lists between isolates.
Prefer doing heavy retrieval, parsing, deserialization, and mapping together inside the isolate when practical, then return the final immutable entities or optimized result shape.
Profile before optimizing, but document the escape hatch up front for large datasets.
```
---
8. Offline-First Rules
The correct offline-first flow is:
```text
Always read from local database
Show local data immediately
Refresh from API when possible
Save API result into local database
UI updates from local database stream
User changes are saved locally first
Pending changes go into sync queue
SyncManager pushes changes later
```
Flutter’s offline-first documentation explains that offline-first apps rely on stored data while disconnected and may synchronize in the background depending on requirements. [2]
Correct read flow
```text
UI watches local database
Repository exposes local stream
API refresh saves into local database
UI updates from local stream
```
Do not do this:
```text
if online → read API
if offline → read local
```
Do this:
```text
always read local
remote only updates local
UI never waits for API before showing cached data
```
Correct write flow
```text
User creates/updates/deletes data
↓
Save change locally first
↓
Mark sync_status as pending
↓
Add task to sync_queue
↓
UI updates immediately from local database
↓
SyncManager pushes change when possible
↓
Remote success updates local record
↓
Mark sync_status as synced
```
Atomic Offline Write Rule
```text
For offline-first mutations, the local entity write and sync_queue enqueue must happen in the same database transaction.
Never allow a local record to be saved without its matching sync task.
Never allow a sync task to exist without its matching local record.
```
Remote Syncable Record Rule
```text
Every syncable remote table or collection must support:
- stable identity
- owner or tenant scope
- created_at
- updated_at
- deleted_at tombstone or equivalent soft-delete marker
- version or revision for conflict detection
- idempotency for create, update, and delete mutations
```
Client-Generated ID Rule
```text
All offline-creatable syncable entities must use a client-generated UUID as their primary local_id.
If the backend generates IDs, store that value separately as nullable remote_id.
The local_id must remain stable before and after sync.
```
Reactive UI Ordering Rule
```text
Active UI streams must sort by stable local keys or user-facing fields.
Do not sort active lists by remote_id, sync timestamps, or other server-generated values.
Server reconciliation must not cause items to jump unexpectedly on screen.
Prefer local UUID primary keys and stable domain sort fields such as estimate_date.
```
---
9. Connectivity Rule
Do not block API calls using a pre-flight connectivity check.
Bad:
```dart
final isOnline = await connectivity.isOnline;

if (!isOnline) return;

final remoteProducts = await remote.getProducts();
```
Reason:
```text
Wi-Fi does not guarantee internet.
Cellular can drop after the check.
Captive portals can make connectivity checks lie.
The API can fail even when connectivity exists.
```
The `connectivity_plus` package explicitly warns not to rely on current connectivity status to decide whether a network request can reliably be made, and says code should guard against timeouts and network-layer errors. [6]
Good:
```dart
try {
  final remoteProducts = await remote.getProducts();
  await local.upsertProducts(
    remoteProducts.map((dto) => dto.toLocalModel()).toList(),
  );
} on NetworkException {
  // Keep showing local data.
} on TimeoutException {
  // Keep showing local data.
}
```
NetworkStatusObserver / ConnectivityObserver is still useful for:
```text
offline banner
sync trigger when connection returns
pausing big uploads on mobile data
showing offline state to user
```
But it should not gate every API request.
---
10. Sync System
For serious offline-first apps, use a SyncManager.
```text
core/sync/
├── sync_manager.dart
├── sync_queue.dart
├── sync_task.dart
├── sync_task_status.dart
├── sync_operation.dart
├── sync_handler.dart
├── conflict_resolver.dart
└── sync_scheduler.dart
```
Important split:
```text
core/sync              = generic sync engine
features/x/data/sync   = feature-specific sync handlers
```
Sync Handler Interface
```dart
abstract class SyncHandler {
  String get entityType;

  Future<Result<Unit>> process(SyncTask task);
}
```
```text
core/sync owns the SyncHandler interface.
features/x/data/sync implements SyncHandler.
Dependency injection registers feature sync handlers into SyncManager.
SyncManager depends on SyncHandler abstractions, not feature classes.
```
Example:
```text
features/estimates/data/sync/
├── estimate_sync_handler.dart
└── estimate_conflict_strategy.dart
```
Rule:
```text
core/sync must not know about Estimate, Order, Product, Customer, or any other feature entity.
Feature-specific sync logic belongs inside that feature.
```
Sync fields for local tables
```text
local_id
remote_id
sync_status
operation_type
retry_count
next_retry_at
last_synced_at
created_at
updated_at
deleted_at
sync_error
last_error
idempotency_key
```
Multi-Tenant Idempotency Key Rule
```text
For multi-user, company, or tenant-based apps, idempotency keys must include the correct ownership scope.

Good:
idempotencyKey = "$userId:$entityId"
idempotencyKey = "$tenantId:$entityId"
idempotencyKey = "$companyId:$entityId"

Avoid:
idempotencyKey = entityId

Reason:
Entity IDs alone may conflict if the backend stores idempotency keys globally or across tenants.

Single-tenant apps may use entityId as the idempotency key.
Multi-user, company, or tenant-based apps must use a scoped idempotency key.
```
Example:
```dart
enum EntitySyncStatus {
  synced,
  pendingCreate,
  pendingUpdate,
  pendingDelete,
  failed,
}
```
```dart
enum SyncTaskStatus {
  pending,
  running,
  completed,
  failed,
  cancelled,
}
```
```dart
enum SyncOperation {
  create,
  update,
  delete,
}
```
Sync Status Naming Rule
```text
Domain entities may use EntitySyncStatus from shared/domain.
Core sync queue uses SyncTaskStatus.
Do not reuse the same SyncStatus name for both entity record state and queue task state.
```
Repository vs SyncManager
Repository:
```text
exposes local streams
writes local data
adds pending sync tasks
refreshes remote data into local cache
```
SyncManager:
```text
reads sync_queue
compacts redundant tasks before processing
retries failed tasks
handles backoff
handles conflicts
pushes local changes to remote
marks tasks complete/failed
```
Sync Queue Compaction Rule
```text
The sync queue must compact tasks per entity before processing.
Create + Delete may only be neutralized if the Create task is still pending and has never been attempted.
If the Create task was already attempted even once, keep the Delete task because the server may have received the create request before the client timed out.
Multiple Update tasks for the same entity should be squashed into one task with the latest state.
If a Delete exists for an entity, older pending Update tasks for that entity must be discarded.
Do not let stale queue rows waste battery, bandwidth, or server capacity.
```
Relational Sync Dependency Rule
```text
Sync processing must respect parent-child dependencies between offline-created entities.
If entity B depends on entity A's remote identifier, A must sync successfully before B can be sent to the backend.
Sync tasks should support dependency metadata such as parent entity references, blocking task ids, or dependency groups.
Do not process dependent child creates until required parent remote ids have been resolved and written back locally.
If a parent sync fails, dependent tasks must remain blocked instead of failing repeatedly.
If a parent sync task is permanently rejected by the server, for example due to failed validation or a business rule violation, all dependent child tasks in the queue must immediately be marked failed or cancelled to prevent the queue from stalling indefinitely.
```
Conflict and Tombstone Rules
```text
Every syncable entity must define a conflict strategy.
Allowed strategies:
- server wins
- client wins
- latest updated_at wins
- manual merge
- field-level merge

Deleted records must use soft delete or tombstones until remote delete is confirmed.
Do not hard-delete locally while a pending delete still needs to sync.
Every syncable feature must define a remote sync contract that covers:
- push operation shape
- pull operation shape
- idempotency key format
- conflict strategy
- tombstone strategy
- required indexes
- remote security rule or RLS policy
```
Example:
```dart
class EstimateRepositoryImpl implements EstimateRepository {
  final EstimateLocalDataSource local;
  final SyncQueue syncQueue;
  final Logger logger;
  final String tenantId;

  EstimateRepositoryImpl({
    required this.local,
    required this.syncQueue,
    required this.logger,
    required this.tenantId,
  });

  @override
  Future<Result<Unit>> saveOfflineFirst(Estimate estimate) async {
    try {
      final localModel = estimate.toLocalModel(
        syncStatus: EntitySyncStatus.pendingCreate,
      );

      await local.transaction(() async {
        await local.upsertEstimate(localModel);

        await syncQueue.enqueue(
          SyncTask(
            entityId: estimate.id,
            entityType: 'estimate',
            operation: SyncOperation.create,
            idempotencyKey: '$tenantId:${estimate.id}',
            createdAt: DateTime.now(),
          ),
        );
      });

      return const Result.success(unit);
    } catch (e, stackTrace) {
      logger.error('Saving estimate failed', e, stackTrace);

      return Result.failure(
        const LocalDatabaseFailure(
          code: FailureCode.estimateSaveFailed,
        ),
      );
    }
  }
}
```
Refresh Policy
```text
Refresh remote data on first screen open, pull-to-refresh, app resume when cache is stale, and when connectivity returns for pending sync.
After successful create, update, or delete reconciliation, refresh or merge local state in a predictable way.
Each repository may define cache staleness thresholds when needed.
```
Background Sync Limitation
```text
Background sync is best-effort.
The app must also trigger sync on:
- app start
- app resume
- pull-to-refresh
- connectivity return
- after successful login or session restore

Do not rely on background workers as the only sync mechanism.
```
Auth and Session Lifecycle Rules
```text
Access token lives in memory.
Refresh token lives in secure storage.
401 responses trigger one refresh attempt.
If refresh fails, clear session and redirect to login.
Logout must clear tokens, user-scoped cache, sync queue, and sensitive local data.
Do not keep previous user data visible after logout.
For multi-user apps, local tables must include user_id, company_id, or tenant_id, or use a separate database per logged-in user.
```
API Client Rules
```text
Every request must have timeout, error mapping, auth token injection, and request/response logging with sensitive fields redacted.
Retry only safe or idempotent requests by default.
Do not blindly retry create, update, or delete unless idempotency keys are used.
Support cancellation where needed and define pagination behavior for list endpoints.
Use tight connectTimeout and receiveTimeout values so sequential mutation queues do not stall for long periods on bad networks.
```
Security Rules
```text
Never log access tokens, refresh tokens, OTP codes, phone numbers, email addresses, or full sensitive payloads.
Logging interceptors must redact sensitive fields.
Secrets must not be stored in the Flutter app.
Use secure storage for tokens.
Use encrypted local persistence when storing sensitive customer or order data.
```
---
11. BLoC Rules
BLoC is your ViewModel.
```text
View      = Page/Widget
ViewModel = BLoC/Cubit
Model     = Domain Entity
```
The BLoC package describes BLoC as event-driven: events are added, event handlers process them, and states are emitted. It also notes that events are processed concurrently by default unless you provide a custom event transformer. [5]
Version Note
```text
These examples assume modern bloc and flutter_bloc versions.
Check package versions before copying patterns such as emit.forEach, emit.onEach, and emit.isDone.
```
---
Modern Stream Rule
Prefer:
```text
emit.forEach
emit.onEach
```
Avoid for normal screen streams:
```text
manual StreamSubscription
private _ProductsUpdated event
manual cancel in close()
```
The official Emitter docs say `emit.forEach` subscribes to a stream and emits the state returned by `onData`; `emit.onEach` subscribes and calls `onData` without directly returning a state. The docs also define `emit.isDone` as whether the handler has completed or been cancelled. [5]
---
Correct BLoC Example
```dart
class ProductListBloc extends Bloc<ProductListEvent, ProductListState> {
  final WatchProductsUseCase watchProducts;
  final RefreshProductsUseCase refreshProducts;

  ProductListBloc({
    required this.watchProducts,
    required this.refreshProducts,
  }) : super(const ProductListState()) {
    on<ProductListStarted>(
      _onStarted,
      transformer: restartable(),
    );

    on<ProductRefreshRequested>(
      _onRefreshRequested,
      transformer: droppable(),
    );

    on<ProductSearchChanged>(
      _onSearchChanged,
      transformer: debounceRestartable(
        const Duration(milliseconds: 300),
      ),
    );
  }

  Future<void> _onStarted(
    ProductListStarted event,
    Emitter<ProductListState> emit,
  ) async {
    emit(
      state.copyWith(
        status: ProductListStatus.loading,
      ),
    );

    // Important:
    // Trigger refresh before await emit.forEach because the local DB stream
    // may be infinite and this handler may stay alive until cancelled.
    add(ProductRefreshRequested());

    await emit.forEach<List<Product>>(
      watchProducts(),
      onData: (products) {
        return state.copyWith(
          status: products.isEmpty
              ? ProductListStatus.empty
              : ProductListStatus.success,
          products: products,
          clearErrorCode: true,
        );
      },
      onError: (error, stackTrace) {
        return state.copyWith(
          status: ProductListStatus.failure,
          errorCode: FailureCode.unknown,
        );
      },
    );
  }

  Future<void> _onRefreshRequested(
    ProductRefreshRequested event,
    Emitter<ProductListState> emit,
  ) async {
    emit(
      state.copyWith(
        isRefreshing: true,
        clearRefreshErrorCode: true,
      ),
    );

    final result = await refreshProducts();

    if (emit.isDone) return;

    result.when(
      success: (_) {
        emit(
          state.copyWith(
            isRefreshing: false,
          ),
        );
      },
      failure: (failure) {
        emit(
          state.copyWith(
            isRefreshing: false,
            refreshErrorCode: failure.code,
          ),
        );
      },
    );
  }

  Future<void> _onSearchChanged(
    ProductSearchChanged event,
    Emitter<ProductListState> emit,
  ) async {
    emit(
      state.copyWith(
        searchQuery: event.query,
      ),
    );
  }
}
```
---
One-Time UI Effect Rule
```text
Persistent screen data belongs in state.
One-time actions belong in UI effects handled by BlocListener.
Examples:
- navigation
- snackbar
- dialog
- bottom sheet
- permission request

Do not model one-time effects as permanent state unless they carry a unique effect id.
```
State Restoration Rule
```text
Persist only the state that materially improves recovery after app restarts, crashes, or OS process death.
Use HydratedBloc, restoration buckets, or explicit local draft persistence for long-running offline forms and multi-step workflows.
Do not hydrate sensitive secrets, access tokens, OTP values, or transient one-time UI effects.
Prefer draft restoration for create/edit flows such as CreateEstimateBloc rather than blindly serializing every screen state.
```
---
12. `emit.isDone` Rule
Add this rule to your team guide:
```text
After every remote await, database await, file upload await, or long async operation inside a BLoC handler, check:

if (emit.isDone) return;

before calling emit().
```
Clarification:
```text
Use emit.isDone after awaited async operations before emitting a new state.
Do not add emit.isDone between normal synchronous emit calls.
```
Use it after:
```text
API calls
file uploads
database transactions
long calculations
payment calls
OTP verification
sync operations
```
Example:
```dart
final result = await verifyOtp(params);

if (emit.isDone) return;

emit(
  state.copyWith(
    status: AuthStatus.authenticated,
  ),
);
```
Why:
```text
The user may leave the screen.
The BLoC handler may be cancelled.
The BLoC may be closed.
Emitting after that can cause runtime errors.
```
---
13. Event Transformer Rules
Use `bloc_concurrency`.
`bloc_concurrency` provides four event transformers: `concurrent`, `sequential`, `droppable`, and `restartable`. `droppable` ignores new events while one is processing, while `restartable` processes only the latest event and cancels previous handlers. [4]
Recommended rules:
```text
Initial stream watch      → restartable
Pull to refresh           → droppable
Search typing             → restartable + debounce
Create/update/delete      → sequential
Sync queue processing     → sequential
Independent logging       → concurrent
```
Debounced Search Rule
```text
Use a custom debounceRestartable transformer for search events.
Do not debounce inside widgets with ad hoc Future.delayed logic.
```
Example:
```dart
import 'package:stream_transform/stream_transform.dart';

EventTransformer<E> debounceRestartable<E>(
  Duration duration,
) {
  return (events, mapper) {
    return restartable<E>().call(
      events.debounce(duration),
      mapper,
    );
  };
}
```
Sequential Safety Rule
```text
Sequential event processing preserves order but does not guarantee later events are still valid.
At the top of each sequential mutation handler, check whether current state still allows the operation.
If the BLoC has entered a blocking failure state, drop or cancel queued follow-up mutations instead of blindly replaying them.
Use idempotent commands where possible so retries and duplicate taps are safe.
```
Examples:
```dart
on<ProductListStarted>(
  _onStarted,
  transformer: restartable(),
);

on<ProductRefreshRequested>(
  _onRefreshRequested,
  transformer: droppable(),
);

on<ProductSearchChanged>(
  _onSearchChanged,
  transformer: debounceRestartable(
    const Duration(milliseconds: 300),
  ),
);

on<EstimateSubmitted>(
  _onEstimateSubmitted,
  transformer: sequential(),
);
```
---
14. BLoC State Style
Use one immutable state object for most production screens.
```dart
enum ProductListStatus {
  initial,
  loading,
  success,
  empty,
  failure,
}

class ProductListState {
  final ProductListStatus status;
  final List<Product> products;
  final bool isRefreshing;
  final bool isOffline;
  final String searchQuery;
  final FailureCode? errorCode;
  final FailureCode? refreshErrorCode;

  const ProductListState({
    this.status = ProductListStatus.initial,
    this.products = const [],
    this.isRefreshing = false,
    this.isOffline = false,
    this.searchQuery = '',
    this.errorCode,
    this.refreshErrorCode,
  });

  ProductListState copyWith({
    ProductListStatus? status,
    List<Product>? products,
    bool? isRefreshing,
    bool? isOffline,
    String? searchQuery,
    FailureCode? errorCode,
    bool clearErrorCode = false,
    FailureCode? refreshErrorCode,
    bool clearRefreshErrorCode = false,
  }) {
    return ProductListState(
      status: status ?? this.status,
      products: products ?? this.products,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isOffline: isOffline ?? this.isOffline,
      searchQuery: searchQuery ?? this.searchQuery,
      errorCode: clearErrorCode
          ? null
          : errorCode ?? this.errorCode,
      refreshErrorCode: clearRefreshErrorCode
          ? null
          : refreshErrorCode ?? this.refreshErrorCode,
    );
  }
}
```
Use one of these:
```text
Equatable
Freezed
manual equality
```
For bigger apps, I recommend `Freezed` because it gives you immutability, equality, sealed unions, and `copyWith`.
---
15. UI Rules with BLoC
Use `BlocBuilder` for rebuilding UI.
```dart
BlocBuilder<ProductListBloc, ProductListState>(
  buildWhen: (previous, current) {
    return previous.status != current.status ||
        previous.products != current.products;
  },
  builder: (context, state) {
    return ProductList(products: state.products);
  },
)
```
Use `BlocListener` for one-time actions:
```text
navigation
snackbar
dialog
toast
bottom sheet
```
The Flutter BLoC docs say `BlocListener` should be used for actions that need to happen once per state change, such as navigation, SnackBar, or Dialog. [3]
Use `BlocConsumer` only when the same widget needs both rebuild and side effects. The docs explicitly say `BlocConsumer` should only be used when it is necessary to both rebuild UI and execute reactions to state changes. [3]
Rebuild Optimization Rule
Use `buildWhen` when one large state object would otherwise rebuild too much UI.
Also break large pages into smaller widgets and let each widget listen only to the state it needs.
Good options:
```text
BlocBuilder with buildWhen
BlocSelector
context.select
small granular widgets
```
Example with `context.select`:
```dart
class ProductCountText extends StatelessWidget {
  const ProductCountText({super.key});

  @override
  Widget build(BuildContext context) {
    final count = context.select(
      (ProductListBloc bloc) => bloc.state.products.length,
    );

    return Text('$count products');
  }
}
```
Rule:
```text
Do not put one giant BlocBuilder around the whole page if only a small widget needs the changed value.
Prefer small widgets, BlocSelector, or context.select for granular rebuilds.
```
Localized Failure Rendering Example:
```dart
final refreshMessage = state.refreshErrorCode == null
    ? null
    : context.l10n.failureMessage(state.refreshErrorCode!);
```
---
16. Event Naming Rules
Good:
```text
ProductListStarted
ProductRefreshRequested
ProductSearchChanged
EstimateSubmitted
OtpRequested
OtpVerified
```
Bad:
```text
GetData
CallApi
ClickButton
ChangeState
```
Rule:
```text
Events should describe what happened, not how to do it.
```
---
17. Cubit vs BLoC
Use Cubit for simple state:
```text
theme
locale
internet status
tab index
simple filter
toggle
small form state
```
Use BLoC for complex flows:
```text
OTP login
product listing
estimate creation
order sync
multi-step forms
offline-first screens
search with debounce
background sync
```
Simple rule:
```text
Cubit = simple commands
BLoC = event-based workflows
```
---
18. Import Rules
Allowed:
```text
presentation → application
presentation → domain
presentation → shared/ui
presentation → shared/domain
presentation → app router/theme if needed

application → domain
application → shared/domain

data → domain
data → shared/domain
data → core/network
data → core/persistence
data → core/error

core → shared/domain

domain → pure Dart only
domain → shared/domain only if shared/domain is pure Dart
```
Not allowed:
```text
domain → Flutter
domain → Dio
domain → database
domain → BLoC
domain → BuildContext
domain → DTOs
domain → LocalModels

data → presentation
core → features
shared/domain → shared/ui
shared/domain → Flutter
shared/ui → features
```
Golden rule:
```text
Outer layers depend inward.
Inner layers do not know outer layers.
```
Presentation Error Boundary Rule
```text
Presentation should import FailureCode and Failure from shared/domain foundation types.
Presentation must not import core/network, core/persistence, core/sync, or technical services from core.
BLoC should not convert raw technical exceptions with infrastructure mappers.
Repositories and use cases should map failures before they reach presentation.
```
Architecture Enforcement
```text
Dependency boundaries must be enforced in CI.
CI must fail when:
- domain/ imports data/
- domain/ imports presentation/
- domain imports Flutter, Dio, database, BLoC, DTOs, or LocalModels
- data/ imports presentation/
- core/ imports features/
- shared/domain imports Flutter or shared/ui
- shared/ui imports features/

Use custom_lint, import_lint, dart_code_metrics, or a CI script.
Architecture rules must not rely only on team discipline.
```
---
19. Naming Rules
```text
Entity:
Product
Estimate
Order
User

Value Object:
Money
PhoneNumber
EmailAddress
OtpCode

Enums:
EntitySyncStatus
SyncTaskStatus
SyncOperation

DTO:
ProductResponseDto
CreateProductRequestDto
EstimateResponseDto

Local Model:
ProductLocalModel
EstimateLocalModel

Mapper:
ProductMapper
EstimateMapper

Repository Interface:
ProductRepository
EstimateRepository

Repository Implementation:
ProductRepositoryImpl
EstimateRepositoryImpl

Use Case:
WatchProductsUseCase
RefreshProductsUseCase
CreateEstimateUseCase
SyncPendingEstimatesUseCase

BLoC:
ProductListBloc
CreateEstimateBloc
AuthBloc

Event:
ProductListStarted
ProductRefreshRequested
EstimateSubmitted
OtpRequested
OtpVerified

State:
ProductListState
CreateEstimateState
AuthState
```
---
20. Avoid Premature Folder Optimization (Folder Fatigue Prevention)
For large features, use full folders:
```text
features/products/
├── domain/
├── application/
├── data/
└── presentation/
```
For small or early-stage features, flatten:
```text
features/auth/data/
├── auth_remote_datasource.dart
├── auth_local_datasource.dart
├── auth_dtos.dart
├── auth_local_model.dart
├── auth_mapper.dart
└── auth_repository_impl.dart
```
When files grow, split:
```text
data/
├── datasources/
├── dtos/
├── local_models/
├── mappers/
└── repositories/
```
Rule:
```text
Start simple.
Split only when the folder has enough files to justify it.
Avoid premature folder optimization.
```
Package Scaling Rule
```text
If the team or codebase grows large enough that one lib/ tree becomes a bottleneck, split features or shared infrastructure into separate Dart or Flutter packages.
Use a workspace tool such as Melos when package boundaries improve ownership, CI speed, parallel development, or release discipline.
Do not force package splitting early, but plan for it as the app and team scale.
```
---
21. Testing Structure
```text
test/
├── core/
│   ├── error/
│   ├── network/
│   └── sync/
│
├── shared/
│   ├── domain/
│   ├── validators/
│   └── ui/
│
└── features/
    ├── auth/
    │   ├── domain/
    │   ├── application/
    │   ├── data/
    │   └── presentation/
    │
    ├── products/
    │   ├── domain/
    │   ├── application/
    │   ├── data/
    │   └── presentation/
    │
    └── estimates/
        ├── domain/
        ├── application/
        ├── data/
        └── presentation/
```
Testing priority:
```text
1. Value objects
2. Use cases
3. Mappers
4. Repository implementations
5. Sync queue
6. BLoCs
7. Important widgets
8. Datasources
9. Architecture boundary tests / lint checks
10. Offline sync conflict tests
11. Auth token refresh tests
12. Database migration tests
13. Remote migration tests
14. RLS or security rules tests
15. API contract tests
16. Sync push and pull tests
17. Idempotency tests
18. Compatibility tests for still-supported old app versions
```
---
22. BLoC Testing Rule
Use `bloc_test` for BLoC tests. The `bloc_test` docs say `blocTest` creates a BLoC-specific test case, asserts emitted states in order after `act`, and closes the bloc stream before evaluating expectations so no additional states are emitted. [7]
For `emit.forEach` with infinite database streams, use `StreamController`.
Example:
```dart
void main() {
  late StreamController<List<Product>> productController;
  late Completer<Result<Unit>> refreshCompleter;
  late WatchProductsUseCase watchProducts;
  late RefreshProductsUseCase refreshProducts;

  setUp(() {
    productController = StreamController<List<Product>>();
    refreshCompleter = Completer<Result<Unit>>();

    watchProducts = MockWatchProductsUseCase();
    refreshProducts = MockRefreshProductsUseCase();

    when(() => watchProducts()).thenAnswer(
      (_) => productController.stream,
    );

    when(() => refreshProducts()).thenAnswer(
      (_) => refreshCompleter.future,
    );
  });

  tearDown(() async {
    await productController.close();
  });

  blocTest<ProductListBloc, ProductListState>(
    'emits loading, refreshing, success, then refresh completed',
    build: () {
      return ProductListBloc(
        watchProducts: watchProducts,
        refreshProducts: refreshProducts,
      );
    },
    act: (bloc) async {
      bloc.add(ProductListStarted());

      await Future<void>.delayed(Duration.zero);

      productController.add([
        Product(
          id: '1',
          name: 'Gate',
          price: Money.pkr(1000),
          isAvailable: true,
        ),
      ]);

      await Future<void>.delayed(Duration.zero);

      refreshCompleter.complete(
        const Result.success(unit),
      );
    },
    wait: const Duration(milliseconds: 20),
    expect: () => [
      isA<ProductListState>().having(
        (state) => state.status,
        'status',
        ProductListStatus.loading,
      ),
      isA<ProductListState>().having(
        (state) => state.isRefreshing,
        'isRefreshing',
        true,
      ),
      isA<ProductListState>()
          .having(
            (state) => state.status,
            'status',
            ProductListStatus.success,
          )
          .having(
            (state) => state.products.length,
            'products length',
            1,
          ),
      isA<ProductListState>().having(
        (state) => state.isRefreshing,
        'isRefreshing',
        false,
      ),
    ],
  );
}
```
Testing rules:
```text
Use StreamController for repository streams.
Close StreamController in tearDown.
Use blocTest for state order.
Use mocktail/mockito for dependencies.
Test success, empty, failure, refresh, and cancellation.
Do not let infinite streams hang tests.
```
---
23. Recommended Packages
Use these categories:
```text
Architecture / linting:
custom_lint
import_lint
very_good_analysis or flutter_lints
dart_code_metrics

State management:
flutter_bloc
bloc
bloc_concurrency

State restoration:
hydrated_bloc

Dependency injection:
get_it
injectable

Networking:
dio
retrofit or manual ApiClient

Local database:
drift or isar
sqflite for simpler SQL apps
hive only for simple key-value/object storage

Models:
freezed
json_serializable
equatable if not using freezed

Functional result types:
fpdart or dartz
or custom Freezed Result union

Storage:
flutter_secure_storage
shared_preferences

Connectivity:
connectivity_plus

Stream utilities:
stream_transform

Testing:
bloc_test
mocktail
flutter_test
integration_test
```
Code Generation Rule
```text
Generated files must not be edited manually.
Run build_runner after changing DTOs, Freezed models, Injectable modules, or Retrofit APIs.

Command:
dart run build_runner build --delete-conflicting-outputs
```
---
24. Skills You Need
Dart Skills
```text
classes
abstract classes
interfaces
sealed classes
generics
extension methods
async/await
streams
StreamController
immutability
error handling
value equality
functional error handling
```
Flutter Skills
```text
widgets
layouts
forms
validation
routing
themes
localization
responsive UI
BuildContext rules
widget lifecycle
```
BLoC Skills
```text
BlocProvider
BlocBuilder
BlocListener
BlocConsumer
Cubit vs BLoC
event design
state design
buildWhen
listenWhen
emit.forEach
emit.onEach
emit.isDone
bloc_concurrency
bloc_test
context.select
BlocSelector
```
Clean Architecture Skills
```text
entities
value objects
repository contracts
repository implementations
use cases
DTOs
local models
mappers
dependency direction
dependency injection
```
Offline-First Skills
```text
local database as source of truth
remote refresh
sync queue
pending create/update/delete
idempotency keys
retry policy
conflict resolution
deleted_at handling
background sync
database migrations
```
Database Migration Rule
```text
Local and remote database migrations are separate and must be tracked separately.

Every local database schema change must include:
- local migration
- local migration test
- backward compatibility check
- seed data preservation check

Every remote database schema change must include:
- remote migration or Firestore migration script
- schema changelog entry
- migration test
- seed data preservation check
- index review
- security rule or RLS review
- DTO mapper review
- sync compatibility review
- rollback or forward-fix plan
```
Testing Skills
```text
unit testing
bloc testing
repository testing
mapper testing
fake datasource
mock repository
StreamController testing
widget testing
integration testing
```
Team Skills
```text
code reviews
naming consistency
feature ownership
architecture boundaries
pull request checklist
test coverage
CI/CD basics
release management
logging and crash reporting
```
---
25. Development Order
Follow this order when building the app:
```text
1. Create app/, core/, shared/ base folders
2. Set up routing, theme, DI, shared/domain error/result foundation types
3. Set up ApiClient
4. Set up database
5. Set up auth feature
6. Add repository contracts
7. Add datasources
8. Add DTOs/local models/mappers
9. Add use cases
10. Add BLoC/Cubit
11. Add pages/widgets
12. Add offline sync queue
13. Add tests
14. Add logging/crash reporting
15. Add CI/CD
```
Definition of Done
```text
A feature is not complete until:
- domain rules are tested
- use cases are tested
- mappers are tested
- BLoC states are tested
- repository errors return FailureCode
- no boundary rule is violated
- sync behavior is tested if the feature is offline-first
- sensitive logs are redacted
- UI handles loading, empty, success, failure, and offline states

A remote-backed feature is not complete until:
- remote schema is documented
- remote migration exists
- migration test exists
- DTOs are updated
- LocalModels are updated if needed
- mappers are updated
- mapper tests pass
- API contract is updated
- indexes are documented
- security rules or RLS policies are updated
- sync contract is updated
- conflict strategy is documented
- tombstone behavior is documented
- backward compatibility is checked
- schema changelog is updated
- compatibility matrix is updated when support ranges change
```
---
26. Final Decision Guide
Use this rule for every file:
```text
Is it app setup?
→ app

Is it technical infrastructure?
→ core

Is it reusable pure domain object?
→ shared/domain

Is it reusable UI?
→ shared/ui

Is it business entity or repository contract?
→ feature/domain

Is it an app action/use case?
→ feature/application

Is it API/database/cache/mapping?
→ feature/data

Is it screen/widget/BLoC/state?
→ feature/presentation
```
---
27. Final Golden Rules
```text
Keep domain pure.
Keep BLoC presentation-only.
Keep repository responsible for data access.
Keep use cases responsible for business actions.
Keep core technical only.
Keep shared free from feature logic.
Keep local database as source of truth.
Use EntitySyncStatus for domain records.
Use SyncTaskStatus for sync queue tasks.
BLoC stores FailureCode, not localized messages.
Repository enqueues sync work; SyncManager processes sync work.
Money must be used for all business currency values.
Do not gate API calls with connectivity checks.
Use emit.forEach/onEach for streams.
Use emit.isDone after long awaits.
Use bloc_test for BLoC tests.
Use compiler-enforced Result handling.
Use context.select, BlocSelector, or granular widgets for rebuild optimization.
Keep core sync generic and feature sync handlers inside features.
Use folder flattening when features are small.
Split folders only when complexity grows.
```
---
28. Remote Backend Schema And Versioning Standard
Treat the remote backend as a separate, versioned system.
```text
Flutter application architecture and remote backend architecture are separate but connected contracts.

Flutter side:
- Entity
- DTO
- LocalModel
- Repository
- Sync queue
- Local database migrations

Remote side:
- Remote database schema
- Remote migrations
- API contract
- indexes
- security rules or RLS policies
- seed data
- data migration scripts
- schema version history
```
Core rule:
```text
The Flutter app must not guess the remote schema from entities.
The remote schema must be explicitly documented, migrated, reviewed, tested, and versioned.
backend/ is the source of truth for remote schema, migrations, indexes, rules, and backend compatibility.
lib/ is the source of truth for Flutter application architecture.
```
Recommended root structure:
```text
project_root/
├── lib/
│   └── Flutter app code
├── backend/
│   ├── README.md
│   ├── backend_decision.md
│   ├── compatibility_matrix.md
│   ├── schema_changelog.md
│   ├── environments/
│   │   ├── local.md
│   │   ├── development.md
│   │   ├── staging.md
│   │   └── production.md
│   ├── api/
│   │   ├── openapi.yaml
│   │   ├── versioning.md
│   │   ├── error_codes.md
│   │   └── sync_contract.md
│   ├── postgres/
│   │   ├── schemas/
│   │   ├── migrations/
│   │   ├── indexes/
│   │   ├── policies/
│   │   ├── functions/
│   │   ├── seeds/
│   │   ├── tests/
│   │   └── rollback/
│   ├── firebase/
│   │   ├── firestore_schema.md
│   │   ├── firestore.rules
│   │   ├── firestore.indexes.json
│   │   ├── firebase.json
│   │   ├── migrations/
│   │   ├── seeds/
│   │   └── tests/
│   └── adr/
└── test/
```
Versioning rule:
```text
Track compatibility at four levels:
1. Flutter app version
2. API contract version
3. Remote database schema version
4. Local database schema version

The app must know which API and backend schema range it supports.
The backend must know the minimum app version it supports.
Use backend/compatibility_matrix.md to document supported ranges.
```
Per-feature remote contract rule:
```text
Every syncable feature must have a remote schema contract document that defines:
- feature owner
- Flutter Entity, DTO, LocalModel, Mapper, and Repository files
- remote table or collection name
- ownership scope such as tenant_id, company_id, or user_id
- ID strategy
- syncability
- soft delete strategy
- conflict strategy
- required indexes
- security rules or RLS policy
- API endpoints
- field-by-field DTO mapping
```
Remote field baseline:
```text
Identity:
- id
- tenant_id or company_id or user_id

Audit:
- created_at
- updated_at
- created_by
- updated_by

Sync:
- version or revision
- deleted_at
- last_mutation_id
- client_updated_at, optional
- source_device_id, optional

Business:
- feature-specific fields
```
Migration and rollout rules:
```text
Use forward-only production migrations.
Never edit a migration that has already been applied to staging or production.
Create a new corrective migration instead.
One migration should do one logical thing.
Every migration must have a matching schema changelog entry.
Every migration must be tested from an empty database and from the previous production schema.
Use the rollout pattern: Expand -> Backfill -> Dual-read or Dual-write -> Switch -> Contract.
```
Security and indexing rules:
```text
Remote security is not optional.
Client-side validation is UX only; real authorization and ownership enforcement must happen remotely.
Every table or collection must define who can read, create, update, and delete.
Every query used by Flutter must be documented.
Every required index must be committed to the repo source of truth.
Do not rely on console-only rule or index changes.
```
API and DTO versioning rules:
```text
If Flutter talks to REST or GraphQL, all endpoints must be versioned such as /v1/products.
Breaking API changes require a new API version.
Every remote DTO belongs to an API or backend contract version.
Do not reuse old DTO names for incompatible response shapes.
Mapper tests are mandatory for every DTO version.
```
Idempotency and sync rules:
```text
Create, update, and delete sync requests must include an idempotency key.
Idempotency keys must be scoped by tenant_id, company_id, or user_id where applicable.
The backend must store idempotency keys and return the same result for duplicate successful requests.
The sync contract must define push shape, pull shape, cursor strategy, conflict response, and tombstone retention.
```
Remote testing and operations rules:
```text
Every remote migration must validate:
- empty database bootstrap
- upgrade from the previous production schema
- seed data preservation
- constraints
- indexes
- security rules or RLS
- sync create, update, and delete behavior
- compatibility with still-supported old app versions

Secrets must stay in CI or deployment secret managers.
Flutter apps must never contain database admin keys.
Production schema changes should flow from Git-managed migrations, rules, and indexes, not from manual console edits.
```
Recommended repo artifacts:
```text
backend/backend_decision.md
backend/compatibility_matrix.md
backend/schema_changelog.md
backend/api/sync_contract.md
backend/environments/local.md
backend/environments/development.md
backend/environments/staging.md
backend/environments/production.md
```
This document defines the approved architecture standard for production Flutter applications built by a multi-developer team.

---
References

[1] Flutter Architecture Guide — https://docs.flutter.dev/app-architecture/guide
[2] Flutter Offline-First Support — https://docs.flutter.dev/app-architecture/design-patterns/offline-first
[3] flutter_bloc Documentation — https://pub.dev/packages/flutter_bloc
[4] bloc_concurrency Documentation — https://pub.dev/packages/bloc_concurrency
[5] bloc Emitter Documentation — https://pub.dev/documentation/bloc/latest/bloc/Emitter-class.html
[6] connectivity_plus Documentation — https://pub.dev/packages/connectivity_plus
[7] bloc_test Documentation — https://pub.dev/packages/bloc_test
[8] stream_transform Documentation — https://pub.dev/packages/stream_transform
[9] hydrated_bloc Documentation — https://pub.dev/packages/hydrated_bloc
