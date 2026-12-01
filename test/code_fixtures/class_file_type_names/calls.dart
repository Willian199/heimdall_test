import 'models.dart' as model;

void topLevel() {
  model.State<List<model.Tipo?>>();
}

class Caller {
  void make() {
    const model.State<List<model.Tipo?>>();
    model.State<List<model.Tipo?>>.named(id: 1);
    new model.State<List<model.Tipo?>>.named(id: 2);
  }
}
