import 'package:flutter_test/flutter_test.dart';
import 'package:maalish_app/services/avatar_service.dart';
import 'package:maalish_app/features/profile/avatar_screen.dart';
import 'package:maalish_app/widgets/avatar_face.dart';
void main(){
 test('twelve starter aliens and twelve permanent reward IDs; legacy human IDs fall back safely',(){
  expect(avatarChoices.where((a)=>a.tier=='starter').length,12);
  expect(avatarChoices.where((a)=>a.tier=='reward').length,12);
  expect(avatarById('youssef').id,'zoombo');
  final c=AvatarCollection.empty();expect(c.owns('zoombo'),true);expect(c.owns('chief'),false);expect(c.owns('unknown'),false);
 });
 test('earned ownership survives changed rules and selection remains explicit',(){
  final c=AvatarCollection.fromJson({'avatarId':'fizzo','earned':['wedan'],'progress':{'completed':1},'selectedOnce':true,'rules':[{'id':'wedan','enabled':false,'metric':'completed','threshold':100}]});
  expect(c.owns('wedan'),true);expect(c.selected,'fizzo');expect(c.owns('chief'),false);
  expect(rewardCondition({'metric':'resumedDays','threshold':3}),'تكملة فضفضات قديمة في 3 يوم مختلف');
 });
}
