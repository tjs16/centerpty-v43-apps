class TitleDesModel {
  String? title;
  String? description;
  String? shortDescription;

  TitleDesModel({this.title, this.description, this.shortDescription});

  TitleDesModel.fromJson(Map<String, dynamic> json) {
    title = json['title'];
    description = json['description'];
    shortDescription = json['short_description'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['title'] = title;
    data['description'] = description;
    data['short_description'] = shortDescription;
    return data;
  }
}