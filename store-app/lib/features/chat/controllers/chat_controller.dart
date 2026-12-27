import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sixam_mart_store/api/api_client.dart';
import 'package:sixam_mart_store/features/notification/domain/models/notification_body_model.dart';
import 'package:sixam_mart_store/features/chat/domain/models/conversation_model.dart';
import 'package:sixam_mart_store/features/chat/domain/models/message_model.dart';
import 'package:sixam_mart_store/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart_store/features/chat/domain/services/chat_service_interface.dart';
import 'package:sixam_mart_store/helper/custom_print_helper.dart';
import 'package:sixam_mart_store/helper/pusher_helper.dart';

class ChatController extends GetxController implements GetxService {
  final ChatServiceInterface chatServiceInterface;
  ChatController({required this.chatServiceInterface});


  List<XFile>? _imageFiles;
  List<XFile>? get imageFiles => _imageFiles;

  bool _isSendButtonActive = false;
  bool get isSendButtonActive => _isSendButtonActive;

  final bool _isSeen = false;
  bool get isSeen => _isSeen;



  bool _isLoading= false;
  bool get isLoading => _isLoading;

  List <XFile>?_chatImage = [];
  List<XFile>? get chatImage => _chatImage;

  int? _pageSize;
  int? get pageSize => _pageSize;

  int? _offset;
  int? get offset => _offset;

  ConversationsModel? _conversationModel;
  ConversationsModel? get conversationModel => _conversationModel;

  ConversationsModel? _searchConversationModel;
  ConversationsModel? get searchConversationModel => _searchConversationModel;

  MessageModel? _messageModel;
  MessageModel? get messageModel => _messageModel;

  Future<void> getConversationList(int offset) async {
    _searchConversationModel = null;
    ConversationsModel? conversationModel = await chatServiceInterface.getConversationList(offset);
    if(conversationModel != null) {
      if(offset == 1) {
        _conversationModel = conversationModel;
      }else {
        _conversationModel!.totalSize = conversationModel.totalSize;
        _conversationModel!.offset = conversationModel.offset;
        _conversationModel!.conversations!.addAll(conversationModel.conversations!);
      }
    }
    update();
  }

  void joinChatListChannel() {
    PusherHelper.subscribeChatList(applyChatListUpdate);
  }

  void leaveChatListChannel() {
    PusherHelper.unsubscribeChatList();
  }

  /// A frame is a full conversation row, so it replaces the listed one and moves it to the top.
  /// Its unread count is the server's own, never a local increment.
  void applyChatListUpdate(Map<String, dynamic> frame) {
    final Conversation row;
    try {
      row = Conversation.fromJson(frame);
    } catch (exception) {
      customPrint('====> Chat list frame ignored, unreadable conversation: $exception');
      return;
    }
    row.unreadMessageCount ??= 0;
    customPrint('====> Chat list row updated via reverb | conversation: ${row.id} | ${frame['change']} | unread: ${row.unreadMessageCount}');
    final List<Conversation>? conversations = _conversationModel?.conversations;
    if(conversations != null) {
      conversations.removeWhere((listed) => listed.id == row.id);
      conversations.insert(0, row);
    }
    update();
  }

  Future<void> searchConversation(String name) async {
    _searchConversationModel = ConversationsModel();
    update();
    ConversationsModel? searchConversationModel = await chatServiceInterface.searchConversationList(name);
    if(searchConversationModel != null) {
      _searchConversationModel = searchConversationModel;
    }
    update();
  }

  void removeSearchMode() {
    _searchConversationModel = null;
    update();
  }

  Future<void> getMessages(int offset, NotificationBodyModel notificationBody, User? user, int? conversationID, {bool firstLoad = false}) async {
    if(firstLoad) {
      _messageModel = null;
    }

    MessageModel? messageModel = await chatServiceInterface.processGetMessage(offset, notificationBody, conversationID);
    if(messageModel == null) {
      customPrint('====> Chat messages not loaded | conversation: $conversationID | type: ${notificationBody.type}'
          ' | customer: ${notificationBody.customerId} | delivery man: ${notificationBody.deliveryManId}');
    }

    if (messageModel != null) {
      if (offset == 1) {
        if(Get.find<ProfileController>().profileModel == null) {
          await Get.find<ProfileController>().getProfile();
        }
        _messageModel = messageModel;
        if(firstLoad) {
          _subscribeOpenConversation();
        }
        if(_messageModel!.conversation == null && user != null) {
          _messageModel!.conversation = Conversation(sender: User(
            id: Get.find<ProfileController>().profileModel!.id, imageFullUrl: Get.find<ProfileController>().profileModel!.imageFullUrl,
            fName: Get.find<ProfileController>().profileModel!.fName, lName: Get.find<ProfileController>().profileModel!.lName,
          ), receiver: user);
        }else if(_messageModel!.conversation != null && _messageModel!.conversation!.receiverType == 'vendor') {
          User? receiver = _messageModel!.conversation!.receiver;
          _messageModel!.conversation!.receiver = _messageModel!.conversation!.sender;
          _messageModel!.conversation!.sender = receiver;
        }
      }else {
        _messageModel!.totalSize = messageModel.totalSize;
        _messageModel!.offset = messageModel.offset;
        _messageModel!.messages!.addAll(messageModel.messages!);
      }
    }
    _isLoading = false;
    update();
  }

  Future<bool> sendMessage({required String message, required NotificationBodyModel? notificationBody, required int? conversationId}) async {
    bool isSuccess = false;
    _isLoading = true;
    update();

    List<MultipartBody> chatImage = chatServiceInterface.processMultipartBody(_chatImage!);
    MessageModel? messageModel = await chatServiceInterface.processSendMessage(notificationBody, chatImage, message, conversationId);

    if (messageModel != null) {
      _imageFiles = [];
      _chatImage = [];
      _isSendButtonActive = false;
      _messageModel = messageModel;
      if(_messageModel!.conversation != null && _messageModel!.conversation!.receiverType == 'vendor') {
        User? receiver = _messageModel!.conversation!.receiver;
        _messageModel!.conversation!.receiver = _messageModel!.conversation!.sender;
        _messageModel!.conversation!.sender = receiver;
      }
      // A brand-new thread only gets its id from the first send, so it is joined here.
      _subscribeOpenConversation();
      isSuccess = true;
    }
    _imageFiles = [];
    _chatImage = [];
    _isLoading = false;
    update();
    return isSuccess;
  }

  void addSocketMessage(Map<String, dynamic> frame) {
    final List<Message>? messages = _messageModel?.messages;
    if(messages == null || '${_messageModel?.conversation?.id}' != '${frame['conversation_id']}') {
      return;
    }
    final Message message;
    try {
      message = Message.fromJson(Map<String, dynamic>.from(frame['message']));
    } catch (exception) {
      customPrint('====> Chat socket frame ignored, unreadable message: $exception');
      return;
    }
    // The frame's message carries no id, so a copy already listed (the vendor's own send,
    // returned by the POST) is matched by sender and time.
    final bool isListed = messages.any((listed) => listed.senderId == message.senderId && listed.createdAt == message.createdAt);
    customPrint('====> Chat message via reverb | conversation: ${frame['conversation_id']} | message: ${frame['message_id']}'
        ' | ${isListed ? 'already in the open chat' : 'added to the open chat'}');
    if(isListed) {
      return;
    }
    messages.insert(0, message);
    update();
  }

  void _subscribeOpenConversation() {
    final int? conversationId = _messageModel?.conversation?.id;
    if(conversationId != null) {
      PusherHelper.subscribeConversation(conversationId, addSocketMessage);
    }
  }

  void leaveConversationChannel() {
    PusherHelper.unsubscribeConversation();
  }

  void pickImage(bool isRemove) async {
    if(isRemove) {
      _imageFiles = [];
      _chatImage = [];
    }else {
      _imageFiles = await ImagePicker().pickMultiImage(imageQuality: 40);
      if (_imageFiles != null) {
        _chatImage = imageFiles;
        _isSendButtonActive = true;
      }
    }
    update();
  }

  void removeImage(int index){
    chatImage!.removeAt(index);
    update();
  }

  void toggleSendButtonActivity() {
    _isSendButtonActive = !_isSendButtonActive;
    update();
  }

}