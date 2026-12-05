import 'models.dart';
import 'models.dart' as model;

@Mark<List<Tipo?>>()
class AnnotatedSubject {
  @Mark<List<Tipo?>>()
  void tagged() {}
}

@model.Mark<List<model.Tipo?>>.named()
class PrefixedAnnotatedSubject {}
