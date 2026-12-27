import 'package:sixam_mart_delivery/helper/data_parser_helper.dart';

class ConfigModel {
  String? businessName;
  String? logo;
  String? address;
  String? phone;
  String? email;
  String? country;
  DefaultLocation? defaultLocation;
  String? currencySymbol;
  String? currencySymbolDirection;
  double? appMinimumVersionAndroid;
  String? appUrlAndroid;
  double? appMinimumVersionIos;
  String? appUrlIos;
  bool? customerVerification;
  bool? scheduleOrder;
  bool? orderDeliveryVerification;
  bool? cashOnDelivery;
  bool? digitalPayment;
  double? perKmShippingCharge;
  double? minimumShippingCharge;
  double? freeDeliveryOver;
  bool? demo;
  bool? maintenanceMode;
  String? orderConfirmationModel;
  bool? showDmEarning;
  bool? showRiderEarning;
  bool? canceledByDeliveryman;
  String? timeformat;
  List<Language>? language;
  bool? toggleVegNonVeg;
  bool? toggleDmRegistration;
  bool? toggleRiderRegistration;
  int? scheduleOrderSlotDuration;
  int? digitAfterDecimalPoint;
  String? distanceUnit;
  double? parcelPerKmShippingCharge;
  double? parcelMinimumShippingCharge;
  ModuleConfig? moduleConfig;
  bool? dmPictureUploadStatus;
  String? additionalChargeName;
  bool? webSocketStatus;
  String? webSocketUri;
  String? webSocketPort;
  String? webSocketKey;
  String? websocketScheme;
  String? disbursementType;
  List<PaymentBody>? activePaymentMethodList;
  double? minAmountToPayDm;
  double? minAmountToPayRider;
  bool? firebaseOtpVerification;
  bool? parcelCancellationStatus;
  ParcelCancellationBasicSetup? parcelCancellationBasicSetup;
  ParcelReturnTimeFee? parcelReturnTimeFee;
  LoyaltyPointData? dmLoyaltyPointData;
  LoyaltyPointData? riderLoyaltyPointData;
  ReferralData? dmReferralData;
  ReferralData? riderReferralData;

  /// Ride Module
  List<String>? vehicleFuelTypes;
  List<String>? vehicleTransmissionTypes;
  int? safetyFeatureStatus;
  int? safetyFeatureMinimumTripDelayTime;
  String? safetyFeatureMinimumTripDelayTimeType;
  int? rideSafetyDelayTimeInSeconds;
  int? safetyFeatureAfterRideCompleteStatus;
  int? afterTripCompleteSafetyFeatureSetTime;
  String? afterTripCompleteSafetyFeatureSetTimeType;
  int? safetyFeatureAfterRideCompleteTimeInSeconds;
  String? safetyFeatureEmergencyGovtNumber;
  int? bidOnFare;
  int? otpConfirmationForTrip;
  int? riderLevelStatus;
  bool? riderCanReviewCustomer;
  List<RiderFaqs>? riderFaqs;
  double? completionRadius;
  double? riderMaxCashInHand;
  MaintenanceModeData? maintenanceModeData;
  bool? productBundleStatus;
  List<String>? productBundleModuleTypes;

  ConfigModel({
    this.businessName,
    this.logo,
    this.address,
    this.phone,
    this.email,
    this.country,
    this.defaultLocation,
    this.currencySymbol,
    this.currencySymbolDirection,
    this.appMinimumVersionAndroid,
    this.appUrlAndroid,
    this.appMinimumVersionIos,
    this.appUrlIos,
    this.customerVerification,
    this.scheduleOrder,
    this.orderDeliveryVerification,
    this.cashOnDelivery,
    this.digitalPayment,
    this.perKmShippingCharge,
    this.minimumShippingCharge,
    this.freeDeliveryOver,
    this.demo,
    this.maintenanceMode,
    this.orderConfirmationModel,
    this.showDmEarning,
    this.canceledByDeliveryman,
    this.timeformat,
    this.language,
    this.toggleVegNonVeg,
    this.toggleDmRegistration,
    this.toggleRiderRegistration,
    this.scheduleOrderSlotDuration,
    this.digitAfterDecimalPoint,
    this.distanceUnit,
    this.moduleConfig,
    this.parcelPerKmShippingCharge,
    this.parcelMinimumShippingCharge,
    this.dmPictureUploadStatus,
    this.additionalChargeName,
    this.webSocketUri,
    this.webSocketPort,
    this.webSocketKey,
    this.websocketScheme,
    this.webSocketStatus,
    this.disbursementType,
    this.activePaymentMethodList,
    this.minAmountToPayDm,
    this.minAmountToPayRider,
    this.firebaseOtpVerification,
    this.parcelCancellationStatus,
    this.parcelCancellationBasicSetup,
    this.parcelReturnTimeFee,
    this.dmLoyaltyPointData,
    this.riderLoyaltyPointData,
    this.dmReferralData,
    this.riderReferralData,

    /// Ride Module
    this.vehicleFuelTypes,
    this.vehicleTransmissionTypes,
    this.safetyFeatureStatus,
    this.afterTripCompleteSafetyFeatureSetTime,
    this.safetyFeatureEmergencyGovtNumber,
    this.safetyFeatureMinimumTripDelayTime,
    this.safetyFeatureMinimumTripDelayTimeType,
    this.bidOnFare,
    this.otpConfirmationForTrip,
    this.riderLevelStatus,
    this.riderCanReviewCustomer,
    this.completionRadius,
    this.showRiderEarning,
    this.riderFaqs,
    this.riderMaxCashInHand,
    this.maintenanceModeData,
    this.productBundleStatus,
    this.productBundleModuleTypes,
  });

  ConfigModel.fromJson(Map<String, dynamic> json) {
    businessName = json['business_name'];
    logo = json['logo'];
    address = json['address'];
    phone = json['phone'];
    email = json['email'];
    country = json['country'];
    defaultLocation = json['default_location'] != null ? DefaultLocation.fromJson(json['default_location']) : null;
    currencySymbol = json['currency_symbol'];
    currencySymbolDirection = json['currency_symbol_direction'];
    appMinimumVersionAndroid =
        json['app_minimum_version_android_deliveryman'] != null ? json['app_minimum_version_android_deliveryman']?.toDouble() : 0.0;
    appUrlAndroid = json['app_url_android_deliveryman'];
    appMinimumVersionIos = json['app_minimum_version_ios_deliveryman'] != null ? json['app_minimum_version_ios_deliveryman']?.toDouble() : 0.0;
    appUrlIos = json['app_url_ios_deliveryman'];
    customerVerification = json['customer_verification'];
    scheduleOrder = json['schedule_order'];
    orderDeliveryVerification = json['order_delivery_verification'];
    cashOnDelivery = json['cash_on_delivery'];
    digitalPayment = DataParserHelper.parseBool(json['digital_payment']);
    perKmShippingCharge = json['per_km_shipping_charge']?.toDouble();
    minimumShippingCharge = json['minimum_shipping_charge']?.toDouble();
    freeDeliveryOver = json['free_delivery_over'] != null ? json['free_delivery_over']?.toDouble() : 0.0;
    demo = json['demo'];
    maintenanceMode = DataParserHelper.parseBool(json['maintenance_mode']);
    orderConfirmationModel = json['order_confirmation_model'];
    showDmEarning = DataParserHelper.parseBool(json['show_dm_earning']);
    canceledByDeliveryman = DataParserHelper.parseBool(json['canceled_by_deliveryman']);
    timeformat = json['timeformat'];
    if (json['language'] != null) {
      language = <Language>[];
      json['language'].forEach((v) {
        language!.add(Language.fromJson(v));
      });
    }
    toggleVegNonVeg = DataParserHelper.parseBool(json['toggle_veg_non_veg']);
    toggleDmRegistration = DataParserHelper.parseBool(json['toggle_dm_registration']);
    toggleRiderRegistration = DataParserHelper.parseBool(json['toggle_rider_registration']);
    scheduleOrderSlotDuration = json['schedule_order_slot_duration'] == 0 ? 30 : json['schedule_order_slot_duration'];
    digitAfterDecimalPoint = json['digit_after_decimal_point'];
    distanceUnit = json['distance_unit'];
    moduleConfig = json['module_config'] != null ? ModuleConfig.fromJson(json['module_config']) : null;
    parcelPerKmShippingCharge = json['parcel_per_km_shipping_charge']?.toDouble();
    parcelMinimumShippingCharge = json['parcel_minimum_shipping_charge']?.toDouble();
    dmPictureUploadStatus = DataParserHelper.parseBool(json['dm_picture_upload_status']);
    additionalChargeName = json['additional_charge_name'];
    webSocketUri = json['websocket_url'];
    webSocketPort = json['websocket_port'].toString();
    webSocketKey = json['websocket_key'];
    websocketScheme = json['websocket_scheme'];
    webSocketStatus = DataParserHelper.parseBool(json['websocket_status']);
    disbursementType = json['disbursement_type'];
    if (json['active_payment_method_list'] != null) {
      activePaymentMethodList = <PaymentBody>[];
      json['active_payment_method_list'].forEach((v) {
        activePaymentMethodList!.add(PaymentBody.fromJson(v));
      });
    }
    minAmountToPayDm = json['min_amount_to_pay_dm']?.toDouble();
    minAmountToPayRider = json['min_amount_to_pay_rider']?.toDouble();
    firebaseOtpVerification = DataParserHelper.parseBool(json['firebase_otp_verification']);
    parcelCancellationStatus = DataParserHelper.parseBool(json['parcel_cancellation_status']);
    parcelCancellationBasicSetup = json['parcel_cancellation_basic_setup'] != null ? ParcelCancellationBasicSetup.fromJson(json['parcel_cancellation_basic_setup']) : null;
    parcelReturnTimeFee = json['parcel_return_time_fee'] != null ? ParcelReturnTimeFee.fromJson(json['parcel_return_time_fee']) : null;
    dmLoyaltyPointData = json['dm_loyality_point_data'] != null ? LoyaltyPointData.fromJson(json['dm_loyality_point_data']) : null;
    riderLoyaltyPointData = json['rider_loyality_point_data'] != null ? LoyaltyPointData.fromJson(json['rider_loyality_point_data']) : null;
    dmReferralData = json['dm_referral_data'] != null ? ReferralData.fromJson(json['dm_referral_data']) : null;
    riderReferralData = json['rider_referral_data'] != null ? ReferralData.fromJson(json['rider_referral_data']) : null;

    vehicleFuelTypes = json['vehicle_fuel_types'] !=null ? json['vehicle_fuel_types'].cast<String>() : [];
    vehicleTransmissionTypes = json['vehicle_transmission_types'] != null ? json['vehicle_transmission_types'].cast<String>() : [];
    safetyFeatureStatus = int.tryParse(json['safety_feature_status'].toString());
    safetyFeatureMinimumTripDelayTime = int.tryParse('${json['ride_safety_delay_time']}');
    safetyFeatureMinimumTripDelayTimeType = json['ride_safety_delay_time_format'];
    rideSafetyDelayTimeInSeconds = int.tryParse('${json['ride_safety_delay_time_in_seconds']}');
    safetyFeatureAfterRideCompleteStatus = int.tryParse('${json['safety_feature_after_ride_complete_status']}');
    afterTripCompleteSafetyFeatureSetTime = int.tryParse(json['safety_feature_after_ride_complete_time'].toString());
    afterTripCompleteSafetyFeatureSetTimeType = json['safety_feature_after_ride_complete_time_format'];
    safetyFeatureAfterRideCompleteTimeInSeconds = int.tryParse('${json['safety_feature_after_ride_complete_time_in_seconds']}');
    safetyFeatureEmergencyGovtNumber = json['emergency_govt_number'];
    bidOnFare = int.tryParse(json['bid_on_fare'].toString());
    otpConfirmationForTrip = int.tryParse( json['ride_otp_confirmation'].toString());
    riderLevelStatus = int.tryParse(json['rider_level_status'].toString());
    riderCanReviewCustomer = json['rider_can_review_customer'] == 1;
    if (json['rider_faqs'] != null) {
      riderFaqs = <RiderFaqs>[];
      json['rider_faqs'].forEach((v) { riderFaqs!.add(RiderFaqs.fromJson(v)); });
    }
    if(json['rider_completion_radius'] != null){
      try{
        completionRadius = json['rider_completion_radius'].toDouble();
      }catch(e){
        completionRadius = double.parse(json['rider_completion_radius'].toString());
      }
    }
    showRiderEarning = json['show_rider_earning'];
    riderMaxCashInHand = json['rider_max_cash_in_hand']?.toDouble();
    maintenanceModeData = json['maintenance_mode_data'] != null ? MaintenanceModeData.fromJson(json['maintenance_mode_data']) : null;
    productBundleStatus = json['product_bundle_status'];
    productBundleModuleTypes = json['product_bundle_module_types'] != null ? json['product_bundle_module_types'].cast<String>() : [];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['business_name'] = businessName;
    data['logo'] = logo;
    data['address'] = address;
    data['phone'] = phone;
    data['email'] = email;
    data['country'] = country;
    if (defaultLocation != null) {
      data['default_location'] = defaultLocation!.toJson();
    }
    data['currency_symbol'] = currencySymbol;
    data['currency_symbol_direction'] = currencySymbolDirection;
    data['app_minimum_version_android'] = appMinimumVersionAndroid;
    data['app_url_android'] = appUrlAndroid;
    data['app_minimum_version_ios'] = appMinimumVersionIos;
    data['app_url_ios'] = appUrlIos;
    data['customer_verification'] = customerVerification;
    data['schedule_order'] = scheduleOrder;
    data['order_delivery_verification'] = orderDeliveryVerification;
    data['cash_on_delivery'] = cashOnDelivery;
    data['digital_payment'] = digitalPayment;
    data['per_km_shipping_charge'] = perKmShippingCharge;
    data['minimum_shipping_charge'] = minimumShippingCharge;
    data['free_delivery_over'] = freeDeliveryOver;
    data['demo'] = demo;
    data['maintenance_mode'] = maintenanceMode;
    data['order_confirmation_model'] = orderConfirmationModel;
    data['show_dm_earning'] = showDmEarning;
    data['canceled_by_deliveryman'] = canceledByDeliveryman;
    data['timeformat'] = timeformat;
    if (language != null) {
      data['language'] = language!.map((v) => v.toJson()).toList();
    }
    data['toggle_veg_non_veg'] = toggleVegNonVeg;
    data['toggle_dm_registration'] = toggleDmRegistration;
    data['schedule_order_slot_duration'] = scheduleOrderSlotDuration;
    data['digit_after_decimal_point'] = digitAfterDecimalPoint;
    data['distance_unit'] = distanceUnit;
    if (moduleConfig != null) {
      data['module_config'] = moduleConfig!.toJson();
    }
    data['parcel_per_km_shipping_charge'] = parcelPerKmShippingCharge;
    data['parcel_minimum_shipping_charge'] = parcelMinimumShippingCharge;
    data['dm_picture_upload_status'] = dmPictureUploadStatus;
    data['additional_charge_name'] = additionalChargeName;
    data['websocket_url'] = webSocketUri;
    data['websocket_port'] = webSocketPort;
    data['websocket_key'] = webSocketKey;
    data['websocket_scheme'] = websocketScheme;
    data['websocket_status'] = webSocketStatus;
    data['disbursement_type'] = disbursementType;
    if (activePaymentMethodList != null) {
      data['active_payment_method_list'] = activePaymentMethodList!.map((v) => v.toJson()).toList();
    }
    data['min_amount_to_pay_dm'] = minAmountToPayDm;
    data['firebase_otp_verification'] = firebaseOtpVerification;
    data['parcel_cancellation_status'] = parcelCancellationStatus;
    if (parcelCancellationBasicSetup != null) {
      data['parcel_cancellation_basic_setup'] = parcelCancellationBasicSetup!.toJson();
    }
    if (parcelReturnTimeFee != null) {
      data['parcel_return_time_fee'] = parcelReturnTimeFee!.toJson();
    }
    if (dmLoyaltyPointData != null) {
      data['dm_loyality_point_data'] = dmLoyaltyPointData!.toJson();
    }
    if (dmReferralData != null) {
      data['dm_referral_data'] = dmReferralData!.toJson();
    }
    if (maintenanceModeData != null) {
      data['maintenance_mode_data'] = maintenanceModeData!.toJson();
    }
    data['product_bundle_status'] = productBundleStatus;
    data['product_bundle_module_types'] = productBundleModuleTypes;
    return data;
  }

  /// How late a ride has to be before the safety check-in is offered.
  ///
  /// One place, because there used to be two: the controller multiplied the value by its unit to
  /// reach seconds while the check-in sheet divided the same value by the same unit, so the timer
  /// and the sentence describing it disagreed. The backend now sends seconds outright; the
  /// value + unit pair is only read when an older backend does not.
  Duration get rideSafetyDelay => Duration(seconds: _safetySeconds(
    rideSafetyDelayTimeInSeconds,
    safetyFeatureMinimumTripDelayTime,
    safetyFeatureMinimumTripDelayTimeType,
  ));

  /// For how long the safety button survives a completed ride. Parsed and exposed; nothing reads it
  /// yet — the after-ride window is not built.
  Duration get afterRideCompleteSafetyWindow => Duration(seconds: _safetySeconds(
    safetyFeatureAfterRideCompleteTimeInSeconds,
    afterTripCompleteSafetyFeatureSetTime,
    afterTripCompleteSafetyFeatureSetTimeType,
  ));

  /// Seconds outright when the backend sends them, else the legacy value + unit, else a minute.
  ///
  /// Zero is treated as unset rather than honoured: a half-configured panel sends it, and a zero
  /// here would become `Timer.periodic(Duration.zero)` — a hot loop, not a disabled feature.
  static int _safetySeconds(int? seconds, int? value, String? unit) {
    if(seconds != null && seconds > 0) return seconds;
    if(value == null || value <= 0) return 60;

    switch(unit) {
      case 'hour': return value * 3600;
      case 'minute': return value * 60;
      default: return value;
    }
  }
}

class RiderFaqs {
  int? id;
  String? question;
  String? answer;
  String? questionAnswerFor;
  int? isActive;
  String? createdAt;
  String? updatedAt;

  RiderFaqs({this.id, this.question, this.answer, this.questionAnswerFor, this.isActive, this.createdAt, this.updatedAt});

  RiderFaqs.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    question = json['question'];
    answer = json['answer'];
    questionAnswerFor = json['question_answer_for'];
    isActive = json['is_active'];
    createdAt = json['created_at'];
    updatedAt = json['updated_at'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = Map<String, dynamic>();
    data['id'] = this.id;
    data['question'] = this.question;
    data['answer'] = this.answer;
    data['question_answer_for'] = this.questionAnswerFor;
    data['is_active'] = this.isActive;
    data['created_at'] = this.createdAt;
    data['updated_at'] = this.updatedAt;
    return data;
  }
}

class DefaultLocation {
  String? lat;
  String? lng;

  DefaultLocation({this.lat, this.lng});

  DefaultLocation.fromJson(Map<String, dynamic> json) {
    lat = json['lat'];
    lng = json['lng'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['lat'] = lat;
    data['lng'] = lng;
    return data;
  }
}

class Language {
  String? key;
  String? value;

  Language({this.key, this.value});

  Language.fromJson(Map<String, dynamic> json) {
    key = json['key'];
    value = json['value'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['key'] = key;
    data['value'] = value;
    return data;
  }
}

class ModuleConfig {
  List<String>? moduleType;
  Module? module;

  ModuleConfig({this.moduleType, this.module});

  ModuleConfig.fromJson(Map<String, dynamic> json) {
    moduleType = json['module_type'].cast<String>();
    module = json[moduleType![0]] != null ? Module.fromJson(json[moduleType![0]]) : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['module_type'] = moduleType;
    if (module != null) {
      data[moduleType![0]] = module!.toJson();
    }
    return data;
  }
}

class Module {
  OrderStatus? orderStatus;
  bool? orderPlaceToScheduleInterval;
  bool? addOn;
  bool? stock;
  bool? vegNonVeg;
  bool? unit;
  bool? orderAttachment;
  bool? showRestaurantText;
  bool? isParcel;
  bool? newVariation;

  Module({
    this.orderStatus,
    this.orderPlaceToScheduleInterval,
    this.addOn,
    this.stock,
    this.vegNonVeg,
    this.unit,
    this.orderAttachment,
    this.showRestaurantText,
    this.isParcel,
    this.newVariation,
  });

  Module.fromJson(Map<String, dynamic> json) {
    orderStatus = json['order_status'] != null ? OrderStatus.fromJson(json['order_status']) : null;
    orderPlaceToScheduleInterval = json['order_place_to_schedule_interval'];
    addOn = json['add_on'];
    stock = json['stock'];
    vegNonVeg = json['veg_non_veg'];
    unit = json['unit'];
    orderAttachment = json['order_attachment'];
    showRestaurantText = json['show_restaurant_text'];
    isParcel = json['is_parcel'];
    newVariation = json['new_variation'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    if (orderStatus != null) {
      data['order_status'] = orderStatus!.toJson();
    }
    data['order_place_to_schedule_interval'] = orderPlaceToScheduleInterval;
    data['add_on'] = addOn;
    data['stock'] = stock;
    data['veg_non_veg'] = vegNonVeg;
    data['unit'] = unit;
    data['order_attachment'] = orderAttachment;
    data['show_restaurant_text'] = showRestaurantText;
    data['is_parcel'] = isParcel;
    data['new_variation'] = newVariation;
    return data;
  }
}

class OrderStatus {
  bool? accepted;

  OrderStatus({this.accepted});

  OrderStatus.fromJson(Map<String, dynamic> json) {
    accepted = json['accepted'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['accepted'] = accepted;
    return data;
  }
}

class PaymentBody {
  String? getWay;
  String? getWayTitle;
  String? getWayImageFullUrl;
  String? storageType;

  PaymentBody({
    this.getWay,
    this.getWayTitle,
    this.getWayImageFullUrl,
    this.storageType,
  });

  PaymentBody.fromJson(Map<String, dynamic> json) {
    getWay = json['gateway'];
    getWayTitle = json['gateway_title'];
    getWayImageFullUrl = json['gateway_image_full_url'];
    storageType = json['storage'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['gateway'] = getWay;
    data['gateway_title'] = getWayTitle;
    data['gateway_image_full_url'] = getWayImageFullUrl;
    data['storage'] = storageType;
    return data;
  }
}

class ParcelCancellationBasicSetup {
  String? returnFeeStatus;
  String? returnFee;

  ParcelCancellationBasicSetup({this.returnFeeStatus, this.returnFee});

  ParcelCancellationBasicSetup.fromJson(Map<String, dynamic> json) {
    returnFeeStatus = json['return_fee_status'];
    returnFee = json['return_fee'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['return_fee_status'] = returnFeeStatus;
    data['return_fee'] = returnFee;
    return data;
  }
}

class ParcelReturnTimeFee {
  bool? status;
  String? parcelReturnTime;
  String? returnTimeType;
  String? returnFeeForDm;

  ParcelReturnTimeFee({this.status, this.parcelReturnTime, this.returnTimeType, this.returnFeeForDm});

  ParcelReturnTimeFee.fromJson(Map<String, dynamic> json) {
    status = DataParserHelper.parseBool(json['status']);
    parcelReturnTime = json['parcel_return_time'];
    returnTimeType = json['return_time_type'];
    returnFeeForDm = json['return_fee_for_dm'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['status'] = status;
    data['parcel_return_time'] = parcelReturnTime;
    data['return_time_type'] = returnTimeType;
    data['return_fee_for_dm'] = returnFeeForDm;
    return data;
  }
}

class LoyaltyPointData {
  bool? loyaltyPointStatus;
  int? loyaltyPointConversionRate;
  int? minLoyaltyPointToConvert;

  LoyaltyPointData({this.loyaltyPointStatus, this.loyaltyPointConversionRate, this.minLoyaltyPointToConvert});

  LoyaltyPointData.fromJson(Map<String, dynamic> json) {
    loyaltyPointStatus = DataParserHelper.parseBool(json['loyality_point_status']);
    loyaltyPointConversionRate = json['loyality_point_conversion_rate'];
    minLoyaltyPointToConvert = json['min_loyality_point_to_convert'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['loyality_point_status'] = loyaltyPointStatus;
    data['loyality_point_conversion_rate'] = loyaltyPointConversionRate;
    data['min_loyality_point_to_convert'] = minLoyaltyPointToConvert;
    return data;
  }
}

class ReferralData {
  bool? referralStatus;
  double? referralAmount;


  ReferralData({this.referralStatus, this.referralAmount});

  ReferralData.fromJson(Map<String, dynamic> json) {
    referralStatus = DataParserHelper.parseBool(json['referal_status']);
    referralAmount = json['referal_amount']?.toDouble();
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['referal_status'] = referralStatus;
    data['referal_amount'] = referralAmount;
    return data;
  }
}

class MaintenanceModeData {
  List<String>? maintenanceSystemSetup;
  MaintenanceDurationSetup? maintenanceDurationSetup;
  MaintenanceMessageSetup? maintenanceMessageSetup;

  MaintenanceModeData({
    this.maintenanceSystemSetup,
    this.maintenanceDurationSetup,
    this.maintenanceMessageSetup,
  });

  MaintenanceModeData.fromJson(Map<String, dynamic> json) {
    maintenanceSystemSetup = json['maintenance_system_setup'] != null ? json['maintenance_system_setup'].cast<String>() : null;
    maintenanceDurationSetup = json['maintenance_duration_setup'] != null ? MaintenanceDurationSetup.fromJson(json['maintenance_duration_setup']) : null;
    maintenanceMessageSetup = json['maintenance_message_setup'] != null ? MaintenanceMessageSetup.fromJson(json['maintenance_message_setup']) : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['maintenance_system_setup'] = maintenanceSystemSetup;
    if (maintenanceDurationSetup != null) {
      data['maintenance_duration_setup'] = maintenanceDurationSetup!.toJson();
    }
    if (maintenanceMessageSetup != null) {
      data['maintenance_message_setup'] = maintenanceMessageSetup!.toJson();
    }
    return data;
  }
}

class MaintenanceDurationSetup {
  String? maintenanceDuration;
  String? startDate;
  String? endDate;

  MaintenanceDurationSetup({
    this.maintenanceDuration,
    this.startDate,
    this.endDate,
  });

  MaintenanceDurationSetup.fromJson(Map<String, dynamic> json) {
    maintenanceDuration = json['maintenance_duration'];
    startDate = json['start_date'];
    endDate = json['end_date'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['maintenance_duration'] = maintenanceDuration;
    data['start_date'] = startDate;
    data['end_date'] = endDate;
    return data;
  }
}

class MaintenanceMessageSetup {
  int? businessNumber;
  int? businessEmail;
  String? maintenanceMessage;
  String? messageBody;

  MaintenanceMessageSetup({this.businessNumber, this.businessEmail, this.maintenanceMessage, this.messageBody});

  MaintenanceMessageSetup.fromJson(Map<String, dynamic> json) {
    businessNumber = json['business_number'];
    businessEmail = json['business_email'];
    maintenanceMessage = json['maintenance_message'];
    messageBody = json['message_body'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['business_number'] = businessNumber;
    data['business_email'] = businessEmail;
    data['maintenance_message'] = maintenanceMessage;
    data['message_body'] = messageBody;
    return data;
  }
}