// Captures real app widgets using synthetic example data, never production accounts.
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:maalish_app/core/theme/app_theme.dart';
import 'package:maalish_app/localization/app_language.dart';
import 'package:maalish_app/features/home/home_shell.dart';
import 'package:maalish_app/features/chat/chat_screen.dart';
import 'package:maalish_app/features/profile/settings_screen.dart';
import 'package:maalish_app/models/chat_message.dart';
import 'package:maalish_app/models/conversation.dart';
import 'package:maalish_app/services/conversation_service.dart';
void main(){
 testWidgets('capture store screenshots from actual bilingual interface',(tester)async{
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('com.llfbandit.record/messages'),(call) async=>null);
  final repo=Platform.environment['MAALISH_REPO']!,out=Directory(Platform.environment['MAALISH_STORE_OUTPUT']!);
  out.createSync(recursive:true);
  tester.view.physicalSize=const Size(900,1600);tester.view.devicePixelRatio=2;
  addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
  for(final family in ['Arial','Roboto','Ahem']){
   final font=FontLoader(family)..addFont(Future.value(ByteData.sublistView(File('$repo/play-store/fonts/NotoSansArabic.ttf').readAsBytesSync())));
   await tester.runAsync(()=>font.load());
  }
  final icons=FontLoader('MaterialIcons')..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));await tester.runAsync(()=>icons.load());
  final emoji=FontLoader('NotoColorEmoji')..addFont(Future.value(ByteData.sublistView(File('$repo/play-store/fonts/NotoColorEmoji.ttf').readAsBytesSync())));await tester.runAsync(()=>emoji.load());
  SharedPreferences.setMockInitialValues({'local:voice_disclosure_v13':true,'local:insights_consent_v12':true});
  final boundary=GlobalKey();
  Future<void> capture(String locale,String name,Widget screen)async{
   print('Capture '+locale+' '+name+' begin');await tester.pumpWidget(const SizedBox());await AppLanguage.instance.choose(locale);
   await tester.pumpWidget(LanguageScope(child:RepaintBoundary(key:boundary,child:MaterialApp(debugShowCheckedModeBanner:false,theme:AppTheme.light.copyWith(elevatedButtonTheme:ElevatedButtonThemeData(style:AppTheme.light.elevatedButtonTheme.style!.copyWith(textStyle:const WidgetStatePropertyAll(TextStyle(fontFamily:'Arial',fontFamilyFallback:['NotoColorEmoji'],fontSize:17,fontWeight:FontWeight.w700)))),textTheme:AppTheme.light.textTheme.apply(fontFamily:'Arial',fontFamilyFallback:const ['NotoColorEmoji'])),locale:Locale(locale),supportedLocales:const[Locale('ar'),Locale('en')],localizationsDelegates:GlobalMaterialLocalizations.delegates,home:screen))));
   print('Capture layout');await tester.pumpAndSettle();await tester.runAsync(()=>Future<void>.delayed(const Duration(milliseconds:700)));await tester.pumpAndSettle();
   expect(tester.takeException(),isNull);
   if(name=='03-reporting'){await tester.tap(find.byKey(const ValueKey('report-store-assistant')));await tester.pumpAndSettle();}
   print('Capture raster');final image=await tester.runAsync(()=>(boundary.currentContext!.findRenderObject() as RenderRepaintBoundary).toImage(pixelRatio:2.4));
   print('Capture bytes');final bytes=await tester.runAsync(()=>image!.toByteData(format:ui.ImageByteFormat.png));File('${out.path}/$locale-$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());image!.dispose();print('Capture done');
  }
  final time=DateTime.utc(2026,12,9,18),service=ConversationService();
  for(final locale in ['ar','en']){
   final messages=[
    SavedMessage('store-user',ChatMessage(text:locale=='ar'?'كان يوم طويل ومحتاج أتكلم شوية.':'It was a long day. I could use a little space to talk.',fromUser:true,createdAt:time)),
    SavedMessage('store-assistant',ChatMessage(text:locale=='ar'?'خد راحتك، أنا سامعك. تحب تبدأ بإيه من اللي حصل النهارده؟':"Take your time. I'm listening. What would you like to start with?",fromUser:false,createdAt:time)),
   ];
   final conversation=Conversation(id:'store-example',title:locale=='ar'?'يوم طويل':'A long day',preview:messages.last.message.text,createdAt:time,lastMessageAt:time,messages:messages);
   await service.save(conversation);await (await SharedPreferences.getInstance()).setBool('local:conversation_dirty:store-example',false);
   await capture(locale,'01-home',const HomeShell());
   await capture(locale,'02-chat',const ChatScreen(conversationId:'store-example'));
   await capture(locale,'03-reporting',const ChatScreen(conversationId:'store-example'));
   await capture(locale,'04-settings',const SettingsScreen());
  }
  await tester.pumpWidget(const SizedBox());await AppLanguage.instance.choose('ar');
 });
}
