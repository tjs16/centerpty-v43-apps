import 'package:sixam_mart_store/helper/data_parser_helper.dart';

class ModulePermissionModel {
  bool? dashboard;
  bool? profile;
  bool? order;
  bool? pos;
  bool? item;
  bool? addon;
  bool? category;
  bool? myCategory;
  bool? flashSale;
  bool? campaign;
  bool? coupon;
  bool? banner;
  bool? advertisement;
  bool? advertisementList;
  bool? advertisementManagement;
  bool? deliveryman;
  bool? deliverymanList;
  bool? deliverymanManagement;
  bool? serviceman;
  bool? servicemanList;
  bool? wallet;
  bool? walletMethod;
  bool? walletManagement;
  bool? role;
  bool? employee;
  bool? expenseReport;
  bool? disbursementReport;
  bool? vatReport;
  bool? storeEarningReport;
  bool? reportSection;
  bool? report;
  bool? storeSetup;
  bool? notificationSetup;
  bool? myShop;
  bool? businessPlan;
  bool? businessSection;
  bool? reviews;
  bool? chat;
  bool? customerEngagement;
  bool? reels;
  bool? serviceBooking;
  bool? serviceRequest;
  bool? customRequest;
  bool? serviceManagement;
  bool? trip;
  bool? vehicle;
  bool? driver;
  bool? marketing;
  bool? businessManagement;
  bool? businessOverview;
  bool? storeManagement;
  bool? businessSettings;
  bool? customWebsite;

  ModulePermissionModel({
    this.dashboard,
    this.profile,
    this.order,
    this.pos,
    this.item,
    this.addon,
    this.category,
    this.myCategory,
    this.flashSale,
    this.campaign,
    this.coupon,
    this.banner,
    this.advertisement,
    this.advertisementList,
    this.advertisementManagement,
    this.deliveryman,
    this.deliverymanList,
    this.deliverymanManagement,
    this.serviceman,
    this.servicemanList,
    this.wallet,
    this.walletMethod,
    this.walletManagement,
    this.role,
    this.employee,
    this.expenseReport,
    this.disbursementReport,
    this.vatReport,
    this.storeEarningReport,
    this.reportSection,
    this.report,
    this.storeSetup,
    this.notificationSetup,
    this.myShop,
    this.businessPlan,
    this.businessSection,
    this.reviews,
    this.chat,
    this.customerEngagement,
    this.reels,
    this.serviceBooking,
    this.serviceRequest,
    this.customRequest,
    this.serviceManagement,
    this.trip,
    this.vehicle,
    this.driver,
    this.marketing,
    this.businessManagement,
    this.businessOverview,
    this.storeManagement,
    this.businessSettings,
    this.customWebsite,
  });

  factory ModulePermissionModel.all(bool value) {
    return ModulePermissionModel(
      dashboard: value,
      profile: value,
      order: value,
      pos: value,
      item: value,
      addon: value,
      category: value,
      myCategory: value,
      flashSale: value,
      campaign: value,
      coupon: value,
      banner: value,
      advertisement: value,
      advertisementList: value,
      advertisementManagement: value,
      deliveryman: value,
      deliverymanList: value,
      deliverymanManagement: value,
      serviceman: value,
      servicemanList: value,
      wallet: value,
      walletMethod: value,
      walletManagement: value,
      role: value,
      employee: value,
      expenseReport: value,
      disbursementReport: value,
      vatReport: value,
      storeEarningReport: value,
      reportSection: value,
      report: value,
      storeSetup: value,
      notificationSetup: value,
      myShop: value,
      businessPlan: value,
      businessSection: value,
      reviews: value,
      chat: value,
      customerEngagement: value,
      reels: value,
      serviceBooking: value,
      serviceRequest: value,
      customRequest: value,
      serviceManagement: value,
      trip: value,
      vehicle: value,
      driver: value,
      marketing: value,
      businessManagement: value,
      businessOverview: value,
      storeManagement: value,
      businessSettings: value,
      customWebsite: value,
    );
  }

  factory ModulePermissionModel.fromRoles(List<String> roles) {
    bool has(String key) => roles.contains(key);

    // Customer engagement (reviews, chat)
    final bool customerEngagement = has('customer_engagement');
    final bool reviews = customerEngagement || has('reviews');
    final bool chat = customerEngagement || has('chat');

    // Business section (store_setup, notification_setup, my_shop, business_plan)
    final bool businessSection = has('business_section');
    final bool storeSetup = businessSection || has('store_setup');
    final bool notificationSetup = businessSection || has('notification_setup');
    final bool myShop = businessSection || has('my_shop');
    final bool businessPlan = businessSection || has('business_plan');

    // Report section (expense_report, store_earning_report, disbursement_report, vat_report)
    final bool reportSection = has('report_section');
    final bool expenseReport = reportSection || has('expense_report');
    final bool storeEarningReport = reportSection || has('store_earning_report') || has('earning_report');
    final bool disbursementReport = reportSection || has('disbursement_report');
    final bool vatReport = reportSection || has('vat_report');

    // Wallet management (wallet, wallet_method)
    final bool walletManagement = has('wallet_management');
    final bool wallet = walletManagement || has('wallet');
    final bool walletMethod = walletManagement || has('wallet_method');

    // Deliveryman management (deliveryman, deliveryman_list)
    final bool deliverymanManagement = has('deliveryman_management');
    final bool deliveryman = deliverymanManagement || has('deliveryman');
    final bool deliverymanList = deliverymanManagement || has('deliveryman_list');

    // Advertisement management (advertisement, advertisement_list)
    final bool advertisementManagement = has('advertisement_management');
    final bool advertisement = advertisementManagement || has('advertisement');
    final bool advertisementList = advertisementManagement || has('advertisement_list');

    // Employee section (employee, role)
    final bool employeeManagement = has('employee');
    final bool role = employeeManagement || has('role');
    final bool employee = employeeManagement;

    // Service module
    final bool serviceManagement = has('service_management');
    final bool serviceBooking = has('service_booking');
    final bool customRequest = has('custom_request');
    final bool serviceman = has('serviceman');
    final bool servicemanList = has('serviceman_list') || serviceman;

    // Rental module
    final bool trip = has('trip');
    final bool vehicle = has('vehicle');
    final bool driver = has('driver');
    final bool marketing = has('marketing');

    // Business level
    final bool businessManagement = has('business_management');
    // business/analytics, earning-chart, top-selling-items, top-rated-items, orders and store-wallet
    // need this key itself; `business_management` no longer implies it.
    final bool businessOverview = has('business_overview');
    final bool storeManagement = has('store_management');
    final bool businessSettings = has('business_settings');

    return ModulePermissionModel(
      dashboard: has('dashboard'),
      profile: has('profile'),
      order: has('order'),
      pos: has('pos'),
      item: has('item'),
      addon: has('addon'),
      category: has('category'),
      myCategory: has('my_category'),
      flashSale: has('flash_sale'),
      campaign: has('campaign'),
      coupon: has('coupon'),
      banner: has('banner'),
      advertisement: advertisement,
      advertisementList: advertisementList,
      advertisementManagement: advertisementManagement,
      deliveryman: deliveryman,
      deliverymanList: deliverymanList,
      deliverymanManagement: deliverymanManagement,
      serviceman: serviceman,
      servicemanList: servicemanList,
      wallet: wallet,
      walletMethod: walletMethod,
      walletManagement: walletManagement,
      role: role,
      employee: employee,
      expenseReport: expenseReport,
      disbursementReport: disbursementReport,
      vatReport: vatReport,
      storeEarningReport: storeEarningReport,
      reportSection: reportSection,
      report: has('report'),
      storeSetup: storeSetup,
      notificationSetup: notificationSetup,
      myShop: myShop,
      businessPlan: businessPlan,
      businessSection: businessSection,
      reviews: reviews,
      chat: chat,
      customerEngagement: customerEngagement,
      reels: has('reels'),
      serviceBooking: serviceBooking,
      serviceRequest: has('service_request'),
      customRequest: customRequest,
      serviceManagement: serviceManagement,
      trip: trip,
      vehicle: vehicle,
      driver: driver,
      marketing: marketing,
      businessManagement: businessManagement,
      businessOverview: businessOverview,
      storeManagement: storeManagement,
      businessSettings: businessSettings,
      customWebsite: has('custom_website'),
    );
  }

  ModulePermissionModel.fromJson(Map<String, dynamic> json) {
    dashboard = DataParserHelper.parseBool(json['dashboard']);
    profile = DataParserHelper.parseBool(json['profile']);
    order = DataParserHelper.parseBool(json['order']);
    pos = DataParserHelper.parseBool(json['pos']);
    item = DataParserHelper.parseBool(json['item']);
    addon = DataParserHelper.parseBool(json['addon']);
    category = DataParserHelper.parseBool(json['category']);
    myCategory = DataParserHelper.parseBool(json['my_category']);
    flashSale = DataParserHelper.parseBool(json['flash_sale']);
    campaign = DataParserHelper.parseBool(json['campaign']);
    coupon = DataParserHelper.parseBool(json['coupon']);
    banner = DataParserHelper.parseBool(json['banner']);
    advertisement = DataParserHelper.parseBool(json['advertisement']);
    advertisementList = DataParserHelper.parseBool(json['advertisement_list']);
    advertisementManagement = DataParserHelper.parseBool(json['advertisement_management']);
    deliveryman = DataParserHelper.parseBool(json['deliveryman']);
    deliverymanList = DataParserHelper.parseBool(json['deliveryman_list']);
    deliverymanManagement = DataParserHelper.parseBool(json['deliveryman_management']);
    serviceman = DataParserHelper.parseBool(json['serviceman']);
    servicemanList = DataParserHelper.parseBool(json['serviceman_list']);
    wallet = DataParserHelper.parseBool(json['wallet']);
    walletMethod = DataParserHelper.parseBool(json['wallet_method']);
    walletManagement = DataParserHelper.parseBool(json['wallet_management']);
    role = DataParserHelper.parseBool(json['role']);
    employee = DataParserHelper.parseBool(json['employee']);
    expenseReport = DataParserHelper.parseBool(json['expense_report']);
    disbursementReport = DataParserHelper.parseBool(json['disbursement_report']);
    vatReport = DataParserHelper.parseBool(json['vat_report']);
    storeEarningReport = DataParserHelper.parseBool(json['store_earning_report'] ?? json['earning_report']);
    reportSection = DataParserHelper.parseBool(json['report_section']);
    report = DataParserHelper.parseBool(json['report']);
    storeSetup = DataParserHelper.parseBool(json['store_setup']);
    notificationSetup = DataParserHelper.parseBool(json['notification_setup']);
    myShop = DataParserHelper.parseBool(json['my_shop']);
    businessPlan = DataParserHelper.parseBool(json['business_plan']);
    businessSection = DataParserHelper.parseBool(json['business_section']);
    reviews = DataParserHelper.parseBool(json['reviews']);
    chat = DataParserHelper.parseBool(json['chat']);
    customerEngagement = DataParserHelper.parseBool(json['customer_engagement']);
    reels = DataParserHelper.parseBool(json['reels']);
    serviceBooking = DataParserHelper.parseBool(json['service_booking']);
    serviceRequest = DataParserHelper.parseBool(json['service_request']);
    customRequest = DataParserHelper.parseBool(json['custom_request']);
    serviceManagement = DataParserHelper.parseBool(json['service_management']);
    trip = DataParserHelper.parseBool(json['trip']);
    vehicle = DataParserHelper.parseBool(json['vehicle']);
    driver = DataParserHelper.parseBool(json['driver']);
    marketing = DataParserHelper.parseBool(json['marketing']);
    businessManagement = DataParserHelper.parseBool(json['business_management']);
    businessOverview = DataParserHelper.parseBool(json['business_overview']);
    storeManagement = DataParserHelper.parseBool(json['store_management']);
    businessSettings = DataParserHelper.parseBool(json['business_settings']);
    customWebsite = DataParserHelper.parseBool(json['custom_website']);
  }

  Map<String, bool?> toJson() {
    final Map<String, bool?> data = <String, bool?>{};
    data['dashboard'] = dashboard;
    data['profile'] = profile;
    data['order'] = order;
    data['pos'] = pos;
    data['item'] = item;
    data['addon'] = addon;
    data['category'] = category;
    data['my_category'] = myCategory;
    data['flash_sale'] = flashSale;
    data['campaign'] = campaign;
    data['coupon'] = coupon;
    data['banner'] = banner;
    data['advertisement'] = advertisement;
    data['advertisement_list'] = advertisementList;
    data['advertisement_management'] = advertisementManagement;
    data['deliveryman'] = deliveryman;
    data['deliveryman_list'] = deliverymanList;
    data['deliveryman_management'] = deliverymanManagement;
    data['serviceman'] = serviceman;
    data['serviceman_list'] = servicemanList;
    data['wallet'] = wallet;
    data['wallet_method'] = walletMethod;
    data['wallet_management'] = walletManagement;
    data['role'] = role;
    data['employee'] = employee;
    data['expense_report'] = expenseReport;
    data['disbursement_report'] = disbursementReport;
    data['vat_report'] = vatReport;
    data['store_earning_report'] = storeEarningReport;
    data['report_section'] = reportSection;
    data['report'] = report;
    data['store_setup'] = storeSetup;
    data['notification_setup'] = notificationSetup;
    data['my_shop'] = myShop;
    data['business_plan'] = businessPlan;
    data['business_section'] = businessSection;
    data['reviews'] = reviews;
    data['chat'] = chat;
    data['customer_engagement'] = customerEngagement;
    data['reels'] = reels;
    data['service_booking'] = serviceBooking;
    data['service_request'] = serviceRequest;
    data['custom_request'] = customRequest;
    data['service_management'] = serviceManagement;
    data['trip'] = trip;
    data['vehicle'] = vehicle;
    data['driver'] = driver;
    data['marketing'] = marketing;
    data['business_management'] = businessManagement;
    data['business_overview'] = businessOverview;
    data['store_management'] = storeManagement;
    data['business_settings'] = businessSettings;
    data['custom_website'] = customWebsite;
    return data;
  }
}
