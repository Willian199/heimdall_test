// Three equal workloads at different scales. Keep each field group in one statement.
abstract final class Sink {
  static void emit(List<int> values) {}
}

// dart format off
class Batch32 {
  late int f0, f1, f2, f3, f4, f5, f6, f7, f8, f9, f10, f11, f12, f13, f14, f15,
      f16, f17, f18, f19, f20, f21, f22, f23, f24, f25, f26, f27, f28, f29, f30, f31;

  void consume() {
    Sink.emit([
      this.f0, this.f1, this.f2, this.f3, this.f4, this.f5, this.f6, this.f7,
      this.f8, this.f9, this.f10, this.f11, this.f12, this.f13, this.f14, this.f15,
      this.f16, this.f17, this.f18, this.f19, this.f20, this.f21, this.f22, this.f23,
      this.f24, this.f25, this.f26, this.f27, this.f28, this.f29, this.f30, this.f31
    ]);
  }
}

class Batch128 {
  late int f0, f1, f2, f3, f4, f5, f6, f7, f8, f9, f10, f11, f12, f13, f14, f15,
      f16, f17, f18, f19, f20, f21, f22, f23, f24, f25, f26, f27, f28, f29, f30, f31,
      f32, f33, f34, f35, f36, f37, f38, f39, f40, f41, f42, f43, f44, f45, f46, f47,
      f48, f49, f50, f51, f52, f53, f54, f55, f56, f57, f58, f59, f60, f61, f62, f63,
      f64, f65, f66, f67, f68, f69, f70, f71, f72, f73, f74, f75, f76, f77, f78, f79,
      f80, f81, f82, f83, f84, f85, f86, f87, f88, f89, f90, f91, f92, f93, f94, f95,
      f96, f97, f98, f99, f100, f101, f102, f103, f104, f105, f106, f107, f108, f109, f110, f111,
      f112, f113, f114, f115, f116, f117, f118, f119, f120, f121, f122, f123, f124, f125, f126, f127;

  void consume() {
    Sink.emit([
      this.f0, this.f1, this.f2, this.f3, this.f4, this.f5, this.f6, this.f7,
      this.f8, this.f9, this.f10, this.f11, this.f12, this.f13, this.f14, this.f15,
      this.f16, this.f17, this.f18, this.f19, this.f20, this.f21, this.f22, this.f23,
      this.f24, this.f25, this.f26, this.f27, this.f28, this.f29, this.f30, this.f31,
      this.f32, this.f33, this.f34, this.f35, this.f36, this.f37, this.f38, this.f39,
      this.f40, this.f41, this.f42, this.f43, this.f44, this.f45, this.f46, this.f47,
      this.f48, this.f49, this.f50, this.f51, this.f52, this.f53, this.f54, this.f55,
      this.f56, this.f57, this.f58, this.f59, this.f60, this.f61, this.f62, this.f63,
      this.f64, this.f65, this.f66, this.f67, this.f68, this.f69, this.f70, this.f71,
      this.f72, this.f73, this.f74, this.f75, this.f76, this.f77, this.f78, this.f79,
      this.f80, this.f81, this.f82, this.f83, this.f84, this.f85, this.f86, this.f87,
      this.f88, this.f89, this.f90, this.f91, this.f92, this.f93, this.f94, this.f95,
      this.f96, this.f97, this.f98, this.f99, this.f100, this.f101, this.f102, this.f103,
      this.f104, this.f105, this.f106, this.f107, this.f108, this.f109, this.f110, this.f111,
      this.f112, this.f113, this.f114, this.f115, this.f116, this.f117, this.f118, this.f119,
      this.f120, this.f121, this.f122, this.f123, this.f124, this.f125, this.f126, this.f127
    ]);
  }
}

class Batch512 {
  late int f0, f1, f2, f3, f4, f5, f6, f7, f8, f9, f10, f11, f12, f13, f14, f15,
      f16, f17, f18, f19, f20, f21, f22, f23, f24, f25, f26, f27, f28, f29, f30, f31,
      f32, f33, f34, f35, f36, f37, f38, f39, f40, f41, f42, f43, f44, f45, f46, f47,
      f48, f49, f50, f51, f52, f53, f54, f55, f56, f57, f58, f59, f60, f61, f62, f63,
      f64, f65, f66, f67, f68, f69, f70, f71, f72, f73, f74, f75, f76, f77, f78, f79,
      f80, f81, f82, f83, f84, f85, f86, f87, f88, f89, f90, f91, f92, f93, f94, f95,
      f96, f97, f98, f99, f100, f101, f102, f103, f104, f105, f106, f107, f108, f109, f110, f111,
      f112, f113, f114, f115, f116, f117, f118, f119, f120, f121, f122, f123, f124, f125, f126, f127,
      f128, f129, f130, f131, f132, f133, f134, f135, f136, f137, f138, f139, f140, f141, f142, f143,
      f144, f145, f146, f147, f148, f149, f150, f151, f152, f153, f154, f155, f156, f157, f158, f159,
      f160, f161, f162, f163, f164, f165, f166, f167, f168, f169, f170, f171, f172, f173, f174, f175,
      f176, f177, f178, f179, f180, f181, f182, f183, f184, f185, f186, f187, f188, f189, f190, f191,
      f192, f193, f194, f195, f196, f197, f198, f199, f200, f201, f202, f203, f204, f205, f206, f207,
      f208, f209, f210, f211, f212, f213, f214, f215, f216, f217, f218, f219, f220, f221, f222, f223,
      f224, f225, f226, f227, f228, f229, f230, f231, f232, f233, f234, f235, f236, f237, f238, f239,
      f240, f241, f242, f243, f244, f245, f246, f247, f248, f249, f250, f251, f252, f253, f254, f255,
      f256, f257, f258, f259, f260, f261, f262, f263, f264, f265, f266, f267, f268, f269, f270, f271,
      f272, f273, f274, f275, f276, f277, f278, f279, f280, f281, f282, f283, f284, f285, f286, f287,
      f288, f289, f290, f291, f292, f293, f294, f295, f296, f297, f298, f299, f300, f301, f302, f303,
      f304, f305, f306, f307, f308, f309, f310, f311, f312, f313, f314, f315, f316, f317, f318, f319,
      f320, f321, f322, f323, f324, f325, f326, f327, f328, f329, f330, f331, f332, f333, f334, f335,
      f336, f337, f338, f339, f340, f341, f342, f343, f344, f345, f346, f347, f348, f349, f350, f351,
      f352, f353, f354, f355, f356, f357, f358, f359, f360, f361, f362, f363, f364, f365, f366, f367,
      f368, f369, f370, f371, f372, f373, f374, f375, f376, f377, f378, f379, f380, f381, f382, f383,
      f384, f385, f386, f387, f388, f389, f390, f391, f392, f393, f394, f395, f396, f397, f398, f399,
      f400, f401, f402, f403, f404, f405, f406, f407, f408, f409, f410, f411, f412, f413, f414, f415,
      f416, f417, f418, f419, f420, f421, f422, f423, f424, f425, f426, f427, f428, f429, f430, f431,
      f432, f433, f434, f435, f436, f437, f438, f439, f440, f441, f442, f443, f444, f445, f446, f447,
      f448, f449, f450, f451, f452, f453, f454, f455, f456, f457, f458, f459, f460, f461, f462, f463,
      f464, f465, f466, f467, f468, f469, f470, f471, f472, f473, f474, f475, f476, f477, f478, f479,
      f480, f481, f482, f483, f484, f485, f486, f487, f488, f489, f490, f491, f492, f493, f494, f495,
      f496, f497, f498, f499, f500, f501, f502, f503, f504, f505, f506, f507, f508, f509, f510, f511;

  void consume() {
    Sink.emit([
      this.f0, this.f1, this.f2, this.f3, this.f4, this.f5, this.f6, this.f7,
      this.f8, this.f9, this.f10, this.f11, this.f12, this.f13, this.f14, this.f15,
      this.f16, this.f17, this.f18, this.f19, this.f20, this.f21, this.f22, this.f23,
      this.f24, this.f25, this.f26, this.f27, this.f28, this.f29, this.f30, this.f31,
      this.f32, this.f33, this.f34, this.f35, this.f36, this.f37, this.f38, this.f39,
      this.f40, this.f41, this.f42, this.f43, this.f44, this.f45, this.f46, this.f47,
      this.f48, this.f49, this.f50, this.f51, this.f52, this.f53, this.f54, this.f55,
      this.f56, this.f57, this.f58, this.f59, this.f60, this.f61, this.f62, this.f63,
      this.f64, this.f65, this.f66, this.f67, this.f68, this.f69, this.f70, this.f71,
      this.f72, this.f73, this.f74, this.f75, this.f76, this.f77, this.f78, this.f79,
      this.f80, this.f81, this.f82, this.f83, this.f84, this.f85, this.f86, this.f87,
      this.f88, this.f89, this.f90, this.f91, this.f92, this.f93, this.f94, this.f95,
      this.f96, this.f97, this.f98, this.f99, this.f100, this.f101, this.f102, this.f103,
      this.f104, this.f105, this.f106, this.f107, this.f108, this.f109, this.f110, this.f111,
      this.f112, this.f113, this.f114, this.f115, this.f116, this.f117, this.f118, this.f119,
      this.f120, this.f121, this.f122, this.f123, this.f124, this.f125, this.f126, this.f127,
      this.f128, this.f129, this.f130, this.f131, this.f132, this.f133, this.f134, this.f135,
      this.f136, this.f137, this.f138, this.f139, this.f140, this.f141, this.f142, this.f143,
      this.f144, this.f145, this.f146, this.f147, this.f148, this.f149, this.f150, this.f151,
      this.f152, this.f153, this.f154, this.f155, this.f156, this.f157, this.f158, this.f159,
      this.f160, this.f161, this.f162, this.f163, this.f164, this.f165, this.f166, this.f167,
      this.f168, this.f169, this.f170, this.f171, this.f172, this.f173, this.f174, this.f175,
      this.f176, this.f177, this.f178, this.f179, this.f180, this.f181, this.f182, this.f183,
      this.f184, this.f185, this.f186, this.f187, this.f188, this.f189, this.f190, this.f191,
      this.f192, this.f193, this.f194, this.f195, this.f196, this.f197, this.f198, this.f199,
      this.f200, this.f201, this.f202, this.f203, this.f204, this.f205, this.f206, this.f207,
      this.f208, this.f209, this.f210, this.f211, this.f212, this.f213, this.f214, this.f215,
      this.f216, this.f217, this.f218, this.f219, this.f220, this.f221, this.f222, this.f223,
      this.f224, this.f225, this.f226, this.f227, this.f228, this.f229, this.f230, this.f231,
      this.f232, this.f233, this.f234, this.f235, this.f236, this.f237, this.f238, this.f239,
      this.f240, this.f241, this.f242, this.f243, this.f244, this.f245, this.f246, this.f247,
      this.f248, this.f249, this.f250, this.f251, this.f252, this.f253, this.f254, this.f255,
      this.f256, this.f257, this.f258, this.f259, this.f260, this.f261, this.f262, this.f263,
      this.f264, this.f265, this.f266, this.f267, this.f268, this.f269, this.f270, this.f271,
      this.f272, this.f273, this.f274, this.f275, this.f276, this.f277, this.f278, this.f279,
      this.f280, this.f281, this.f282, this.f283, this.f284, this.f285, this.f286, this.f287,
      this.f288, this.f289, this.f290, this.f291, this.f292, this.f293, this.f294, this.f295,
      this.f296, this.f297, this.f298, this.f299, this.f300, this.f301, this.f302, this.f303,
      this.f304, this.f305, this.f306, this.f307, this.f308, this.f309, this.f310, this.f311,
      this.f312, this.f313, this.f314, this.f315, this.f316, this.f317, this.f318, this.f319,
      this.f320, this.f321, this.f322, this.f323, this.f324, this.f325, this.f326, this.f327,
      this.f328, this.f329, this.f330, this.f331, this.f332, this.f333, this.f334, this.f335,
      this.f336, this.f337, this.f338, this.f339, this.f340, this.f341, this.f342, this.f343,
      this.f344, this.f345, this.f346, this.f347, this.f348, this.f349, this.f350, this.f351,
      this.f352, this.f353, this.f354, this.f355, this.f356, this.f357, this.f358, this.f359,
      this.f360, this.f361, this.f362, this.f363, this.f364, this.f365, this.f366, this.f367,
      this.f368, this.f369, this.f370, this.f371, this.f372, this.f373, this.f374, this.f375,
      this.f376, this.f377, this.f378, this.f379, this.f380, this.f381, this.f382, this.f383,
      this.f384, this.f385, this.f386, this.f387, this.f388, this.f389, this.f390, this.f391,
      this.f392, this.f393, this.f394, this.f395, this.f396, this.f397, this.f398, this.f399,
      this.f400, this.f401, this.f402, this.f403, this.f404, this.f405, this.f406, this.f407,
      this.f408, this.f409, this.f410, this.f411, this.f412, this.f413, this.f414, this.f415,
      this.f416, this.f417, this.f418, this.f419, this.f420, this.f421, this.f422, this.f423,
      this.f424, this.f425, this.f426, this.f427, this.f428, this.f429, this.f430, this.f431,
      this.f432, this.f433, this.f434, this.f435, this.f436, this.f437, this.f438, this.f439,
      this.f440, this.f441, this.f442, this.f443, this.f444, this.f445, this.f446, this.f447,
      this.f448, this.f449, this.f450, this.f451, this.f452, this.f453, this.f454, this.f455,
      this.f456, this.f457, this.f458, this.f459, this.f460, this.f461, this.f462, this.f463,
      this.f464, this.f465, this.f466, this.f467, this.f468, this.f469, this.f470, this.f471,
      this.f472, this.f473, this.f474, this.f475, this.f476, this.f477, this.f478, this.f479,
      this.f480, this.f481, this.f482, this.f483, this.f484, this.f485, this.f486, this.f487,
      this.f488, this.f489, this.f490, this.f491, this.f492, this.f493, this.f494, this.f495,
      this.f496, this.f497, this.f498, this.f499, this.f500, this.f501, this.f502, this.f503,
      this.f504, this.f505, this.f506, this.f507, this.f508, this.f509, this.f510, this.f511
    ]);
  }
}
// dart format on
