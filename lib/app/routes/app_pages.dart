import 'package:get/get.dart';

import '../modules/add_edit_purchase/bindings/add_edit_purchase_binding.dart';
import '../modules/add_edit_purchase/views/add_edit_purchase_view.dart';
import '../modules/add_new_devices/bindings/add_new_devices_binding.dart';
import '../modules/add_new_devices/views/add_new_devices_view.dart';
import '../modules/admin_profile/bindings/admin_profile_binding.dart';
import '../modules/admin_profile/views/admin_profile_view.dart';
import '../modules/auth/bindings/auth_binding.dart';
import '../modules/auth/views/auth_view.dart';
import '../modules/categories/bindings/categories_binding.dart';
import '../modules/categories/views/categories_view.dart';
import '../modules/dashboard/bindings/dashboard_binding.dart';
import '../modules/dashboard/views/dashboard_view.dart';
import '../modules/dues_tracker/bindings/dues_tracker_binding.dart';
import '../modules/login_screen/bindings/login_screen_binding.dart';
import '../modules/login_screen/views/login_screen_view.dart';
import '../modules/my_contacts/bindings/my_contacts_binding.dart';
import '../modules/generate_bill/bindings/generate_bill_binding.dart';
import '../modules/generate_bill/views/generate_bill_create_view.dart';
import '../modules/generate_bill/views/generate_bill_preview_view.dart';
import '../modules/image_to_text/bindings/image_to_text_binding.dart';
import '../modules/my_devices/bindings/my_devices_binding.dart';
import '../modules/my_purchases/bindings/my_purchases_binding.dart';
import '../modules/my_purchases_details/bindings/my_purchases_details_binding.dart';
import '../modules/my_purchases_details/views/my_purchases_details_view.dart';
import '../modules/payement_method/bindings/payement_method_binding.dart';
import '../modules/personal_task_crud/bindings/personal_task_crud_binding.dart';
import '../modules/personal_task_crud/views/personal_task_crud_view.dart';
import '../modules/personal_tasks/bindings/personal_tasks_binding.dart';
import '../modules/policy_settings/bindings/policy_settings_binding.dart';
import '../modules/policy_settings/views/policy_settings_view.dart';
import '../modules/reminder/bindings/reminder_binding.dart';
import '../modules/reminder_crud/bindings/reminder_crud_binding.dart';
import '../modules/reminder_crud/views/reminder_crud_view.dart';
import '../modules/aegis/bindings/aegis_binding.dart';
import '../modules/aegis/views/aegis_item_form_view.dart';
import '../modules/all_movies/bindings/all_movies_binding.dart';
import '../modules/all_movies/views/all_movies_view.dart';
import '../modules/movies/bindings/movies_binding.dart';
import '../modules/movie_crud/bindings/movie_crud_binding.dart';
import '../modules/movie_crud/views/movie_crud_view.dart';
import '../modules/movie_details/bindings/movie_details_binding.dart';
import '../modules/movie_details/views/movie_details_view.dart';
import '../modules/settings/bindings/settings_binding.dart';
import '../modules/settings/views/settings_view.dart';
import '../modules/sign_up/bindings/sign_up_binding.dart';
import '../modules/sign_up/views/sign_up_view.dart';
import '../modules/smart_map_dashboard/bindings/smart_map_dashboard_binding.dart';
import '../modules/splash_screen/bindings/splash_screen_binding.dart';
import '../modules/splash_screen/views/splash_screen_view.dart';
import '../modules/subscription/bindings/subscription_binding.dart';
import '../modules/subscription_crud/bindings/subscription_crud_binding.dart';
import '../modules/subscription_crud/views/subscription_crud_view.dart';
import '../modules/subscription_details/bindings/subscription_details_binding.dart';
import '../modules/subscription_details/views/subscription_details_view.dart';
import '../modules/view_devices/bindings/view_devices_binding.dart';
import '../modules/view_devices/views/view_devices_view.dart';
import '../modules/error_screen/bindings/error_screen_binding.dart';
import '../modules/error_screen/views/error_screen_view.dart';
import '../modules/weather/bindings/weather_binding.dart';
import '../modules/weather/views/weather_view.dart';
import '../modules/youth_management/bindings/youth_management_binding.dart';
import '../modules/copies_bar/bindings/copies_bar_binding.dart';
import '../modules/pan_save/bindings/pan_save_binding.dart';
import '../modules/api_configuration/bindings/api_configuration_binding.dart';
import '../utils/auth_middleware.dart';

part 'app_routes.dart';

class AppPages {
  AppPages._();

  static const INITIAL = Routes.SPLASH_SCREEN;

  static GetPage _dashboardPage(String name, {Bindings? screenBinding}) {
    return GetPage(
      name: name,
      page: () => const DashboardView(),
      bindings: [DashboardBinding(), if (screenBinding != null) screenBinding],
      middlewares: [AuthMiddleware()],
      transition: Transition.fadeIn,
    );
  }

  static final routes = [
    GetPage(
      name: _Paths.SPLASH_SCREEN,
      page: () => const SplashScreenView(),
      binding: SplashScreenBinding(),
    ),
    GetPage(
      name: _Paths.LOGIN_SCREEN,
      page: () => const LoginScreenView(),
      binding: LoginScreenBinding(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: _Paths.AUTH,
      page: () => const AuthView(),
      binding: AuthBinding(),
    ),
    GetPage(
      name: _Paths.SIGN_UP,
      page: () => const SignUpView(),
      binding: SignUpBinding(),
    ),
    GetPage(
      name: _Paths.ERROR_SCREEN,
      page: () => const ErrorScreenView(),
      binding: ErrorScreenBinding(),
    ),
    GetPage(
      name: _Paths.WEATHER,
      page: () => const WeatherView(),
      binding: WeatherBinding(),
      middlewares: [AuthMiddleware()],
    ),

    // Standalone pages (NOT nested under dashboard)
    GetPage(
      name: _Paths.ADD_NEW_DEVICES,
      page: () => const AddNewDevicesView(),
      binding: AddNewDevicesBinding(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: _Paths.VIEW_DEVICES,
      page: () => const ViewDevicesView(),
      binding: ViewDevicesBinding(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: _Paths.ADMIN_PROFILE,
      page: () => const AdminProfileView(),
      binding: AdminProfileBinding(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: _Paths.POLICY_SETTINGS,
      page: () => const PolicySettingsView(),
      binding: PolicySettingsBinding(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: _Paths.SETTINGS,
      page: () => const SettingsView(),
      binding: SettingsBinding(),
      middlewares: [AuthMiddleware()],
    ),

    // Dashboard-embedded pages
    _dashboardPage(_Paths.DASHBOARD),
    _dashboardPage(_Paths.HOME),
    _dashboardPage(_Paths.MY_DEVICES, screenBinding: MyDevicesBinding()),
    _dashboardPage(_Paths.WARRANTY_TRACKER),
    _dashboardPage(_Paths.EXPENSES),
    _dashboardPage(_Paths.SUPPORT),
    _dashboardPage(_Paths.CATEGORIES, screenBinding: CategoriesBinding()),
    _dashboardPage(_Paths.MY_PURCHASES, screenBinding: MyPurchasesBinding()),
    _dashboardPage(_Paths.SUBSCRIPTION, screenBinding: SubscriptionBinding()),
    _dashboardPage(_Paths.DUES_TRACKER, screenBinding: DuesTrackerBinding()),
    _dashboardPage(
      _Paths.PAYMENT_METHODS,
      screenBinding: PaymentMethodsBinding(),
    ),
    _dashboardPage(_Paths.REMINDER, screenBinding: ReminderBinding()),
    _dashboardPage(
      _Paths.PERSONAL_TASKS,
      screenBinding: PersonalTasksBinding(),
    ),
    _dashboardPage(_Paths.AEGIS, screenBinding: AegisBinding()),
    _dashboardPage(
      _Paths.SMART_MAP_DASHBOARD,
      screenBinding: SmartMapDashboardBinding(),
    ),
    _dashboardPage(_Paths.MY_CONTACTS, screenBinding: MyContactsBinding()),
    _dashboardPage(_Paths.GENERATE_BILL, screenBinding: GenerateBillBinding()),
    _dashboardPage(_Paths.IMAGE_TO_TEXT, screenBinding: ImageToTextBinding()),
    _dashboardPage(_Paths.MOVIES, screenBinding: MoviesBinding()),
    _dashboardPage(
      _Paths.YOUTH_MANAGEMENT,
      screenBinding: YouthManagementBinding(),
    ),
    _dashboardPage(_Paths.COPIES_BAR, screenBinding: CopiesBarBinding()),
    _dashboardPage(_Paths.panSave, screenBinding: PanSaveBinding()),
    _dashboardPage(
      _Paths.apiConfiguration,
      screenBinding: ApiConfigurationBinding(),
    ),

    GetPage(
      name: _Paths.CATEGORIES,
      page: () => const CategoriesView(),
      binding: CategoriesBinding(),
    ),
    GetPage(
      name: _Paths.ADD_EDIT_PURCHASE,
      page: () => const AddEditPurchaseView(),
      binding: AddEditPurchaseBinding(),
    ),
    GetPage(
      name: _Paths.MY_PURCHASES_DETAILS,
      page: () => const MyPurchasesDetailsView(),
      binding: MyPurchasesDetailsBinding(),
    ),
    GetPage(
      name: _Paths.SUBSCRIPTION_DETAILS,
      page: () => SubscriptionDetailsView(),
      binding: SubscriptionDetailsBinding(),
    ),
    GetPage(
      name: _Paths.SUBSCRIPTION_CRUD,
      page: () => const SubscriptionCrudView(),
      binding: SubscriptionCrudBinding(),
    ),
    GetPage(
      name: _Paths.REMINDER_CRUD,
      page: () => const ReminderCrudView(),
      binding: ReminderCrudBinding(),
    ),
    GetPage(
      name: _Paths.PERSONAL_TASK_CRUD,
      page: () => const PersonalTaskCrudView(),
      binding: PersonalTaskCrudBinding(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: _Paths.AEGIS_FORM,
      page: () => const AegisItemFormView(),
      binding: AegisBinding(),
    ),
    GetPage(
      name: _Paths.MOVIE_CRUD,
      page: () => const MovieCrudView(),
      binding: MovieCrudBinding(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: _Paths.ALL_MOVIES,
      page: () => const AllMoviesView(),
      binding: AllMoviesBinding(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: _Paths.MOVIE_DETAILS,
      page: () => const MovieDetailsView(),
      binding: MovieDetailsBinding(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: _Paths.GENERATE_BILL_CREATE,
      page: () => const GenerateBillCreateView(),
      binding: GenerateBillBinding(),
    ),
    GetPage(
      name: _Paths.GENERATE_BILL_PREVIEW,
      page: () => const GenerateBillPreviewView(),
      binding: GenerateBillBinding(),
    ),
  ];
}
