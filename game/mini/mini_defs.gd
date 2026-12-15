class_name MiniDefs
extends RefCounted
## Sự kiện nào, lựa chọn nào được thay cú xúc xắc bằng mini game, và cách chỉ số
## nhân vật đổi độ khó.

const DEFS := {
	"Phòng gym": {"choice": 0, "type": "lift", "name": "Nâng tạ", "how": "Giữ và nhả để ghìm thanh tạ", "cfg": {}},
	"Đi chợ cùng mẹ": {"choice": 1, "type": "pick", "name": "Phụ mẹ nhặt đồ", "cfg": {
		"hint": "Mẹ dặn món nào, nhấc món đó kéo vào giỏ. Mẹ vui thì mới dám xin bánh.",
	}},
	"Gian hàng chợ phiên": {"choice": 0, "type": "pick", "name": "Bán hàng chợ phiên", "cfg": {
		"title": "Gian hàng chợ phiên", "hint": "Khách hỏi món nào, nhấc món đó kéo vào giỏ trước khi họ bỏ đi.",
		"ask": "Khách hỏi: có %s không?", "bar": "Khách hài lòng", "floor": Color("cfe3c1"),
		"items": [
			["bình gốm", "nature/pot_large"], ["chậu nhỏ", "nature/pot_small"], ["cốc sứ", "food/mug"],
			["bát gỗ", "food/bowl"], ["đĩa men", "food/plate"], ["tách trà", "food/cup-tea"],
			["thùng gỗ", "food/barrel"], ["túi vải", "food/bag"], ["hũ mật ong", "food/honey"],
		],
	}},
	"Rượu bia trong các cuộc nhậu": {"choice": 1, "type": "pour", "name": "Rót vừa phải", "cfg": {"floor": Color("d9c7a3")}},
	"Cơn bão": {"choice": 0, "type": "balance", "name": "Giữ mái nhà", "cfg": {
		"title": "Cơn bão · Giữ mái nhà", "scene": "storm", "floor": Color("8fa39a"),
		"hint": "Gió giật từng cơn. Đặt ngón tay rồi kéo sang trái, phải để ghì mái tôn trong vùng xanh.",
	}},
	"Chuyến leo núi": {"choice": 0, "type": "run", "name": "Dẫn đầu lên đỉnh", "cfg": {
		"title": "Leo núi · Dẫn đầu cả nhóm", "floor": Color("b9c2a0"),
	}},
	"Cây ổi hàng xóm": {"choice": 0, "type": "catch", "name": "Hứng ổi", "cfg": {
		"title": "Cây ổi · Hứng cho khéo", "floor": Color("8fd16a"),
	}},
	"Buổi biểu diễn đầu tiên": {"choice": 0, "type": "beat", "name": "Diễn đúng nhịp", "cfg": {"title": "Buổi biểu diễn đầu tiên", "floor": Color("3b3454")}},
	"Đứng trước đám đông": {"choice": 0, "type": "beat", "name": "Nói đúng nhịp", "cfg": {
		"title": "Đứng trước đám đông", "floor": Color("3b3454"), "shirt": Color("2ec4b6"),
		"hint": "Ngắt câu đúng lúc: khi vòng ngoài co khít, vuốt theo mũi tên hoặc chạm nếu là chấm tròn.",
	}},
	# --- Chạy ba làn ---
	"Bị lạc trong chợ": {"choice": 1, "type": "run", "name": "Chạy tìm mẹ", "cfg": {
		"title": "Lạc trong chợ · Chạy tìm mẹ", "bar": "Bình tĩnh", "goal": "Thấy mẹ rồi!", "floor": Color("e9d9b8"),
		"road": Color("d8c49a"), "hills": false, "rock": "home/cardboardBoxClosed", "rock_dim": 1.3, "side": "food/barrel", "side_dim": 1.6,
	}},
	"Trốn học": {"choice": 0, "type": "run", "name": "Chuồn khỏi trường", "cfg": {
		"title": "Trốn học · Chuồn cho êm", "bar": "Chưa bị lộ", "goal": "Thoát rồi!", "floor": Color("a9d18e"),
		"hills": false, "side": "suburb/fence", "side_dim": 2.6, "rock": "nature/plant_bush", "rock_dim": 1.5,
	}},
	"Mùa hè ở quê": {"choice": 0, "type": "run", "name": "Đua ra bờ sông", "cfg": {
		"title": "Mùa hè ở quê · Đua ra sông", "goal": "Tới sông rồi!", "floor": Color("8fd16a"), "road": Color("d9c08a"), "side": "nature/tree_oak",
	}},
	"Chuyến đi một mình": {"choice": 0, "type": "run", "name": "Băng qua đường lạ", "cfg": {
		"title": "Chuyến đi một mình", "goal": "Tới nơi!", "floor": Color("b9c2a0"), "side": "nature/tree_detailed",
	}},
	"Tai nạn bất ngờ": {"choice": 0, "type": "run", "name": "Né cho kịp", "cfg": {
		"title": "Tai nạn bất ngờ · Né cho kịp", "bar": "An toàn", "goal": "Thoát nạn!", "floor": Color("8d919e"),
		"road": Color("6b6f7d"), "hills": false, "side": "city/building-b", "side_dim": 6.0, "rock": "cars/taxi", "rock_dim": 1.9,
	}},
	"Tai nạn xe máy": {"choice": 1, "type": "run", "name": "Lách qua giờ cao điểm", "cfg": {
		"title": "Giờ cao điểm · Lách cho kịp", "bar": "An toàn", "goal": "Kịp giờ!", "floor": Color("8d919e"),
		"road": Color("6b6f7d"), "hills": false, "side": "city/building-d", "side_dim": 6.0, "rock": "cars/sedan", "rock_dim": 1.9,
	}},
	"Cứu người ở bờ sông": {"choice": 0, "type": "run", "name": "Lao tới bờ sông", "cfg": {
		"title": "Cứu người · Lao tới bờ sông", "goal": "Tới kịp!", "floor": Color("8fd16a"), "road": Color("d9c08a"), "side": "nature/tree_default",
	}},
	# --- Giữ thăng bằng ---
	"Chuyến đi cuối": {"choice": 0, "type": "balance", "name": "Bước vững trên dốc", "cfg": {
		"title": "Chuyến đi cuối · Bước cho vững", "scene": "mountain", "floor": Color("b9c2a0"),
	}},
	"Lũ lụt lớn": {"choice": 1, "type": "balance", "name": "Lội nước cứu đồ", "cfg": {
		"title": "Lũ lớn · Lội nước cứu đồ", "scene": "storm", "floor": Color("6f9fc4"),
		"hint": "Nước xiết đẩy bạn lệch. Đặt ngón tay rồi kéo sang trái, phải để trụ lại trong vùng xanh.",
	}},
	"Kiệt sức": {"choice": 2, "type": "balance", "name": "Gồng cho khỏi gục", "cfg": {
		"title": "Kiệt sức · Gồng tiếp", "bar": "Trụ vững", "floor": Color("cfc7e0"),
		"hint": "Cơ thể chao đảo. Đặt ngón tay rồi kéo sang trái, phải để giữ mình trong vùng xanh.",
	}},
	"Một năm không nghỉ": {"choice": 2, "type": "balance", "name": "Giữ nhịp làm việc", "cfg": {
		"title": "Một năm không nghỉ · Giữ nhịp", "bar": "Trụ vững", "floor": Color("cfc7e0"),
		"hint": "Việc dồn từng đợt. Đặt ngón tay rồi kéo sang trái, phải để giữ mình trong vùng xanh.",
	}},
	"Giờ ra chơi": {"choice": 0, "type": "balance", "name": "Đứng vững bênh bạn", "cfg": {
		"title": "Giờ ra chơi · Đứng cho vững", "bar": "Can đảm", "floor": Color("e6d2a4"),
		"hint": "Bị xô đẩy. Đặt ngón tay rồi kéo sang trái, phải để đứng vững trong vùng xanh.",
	}},
	# --- Vuốt đúng nhịp ---
	"Cuộc thi tài năng": {"choice": 0, "type": "beat", "name": "Tỏa sáng trên sân khấu", "cfg": {"title": "Cuộc thi tài năng", "floor": Color("3b3454")}},
	"Cuộc thi lớn": {"choice": 0, "type": "beat", "name": "Màn diễn để đời", "cfg": {"title": "Cuộc thi lớn", "floor": Color("2c2740")}},
	"Tranh cử lớp trưởng": {"choice": 0, "type": "beat", "name": "Bài phát biểu tranh cử", "cfg": {
		"title": "Tranh cử lớp trưởng", "floor": Color("3b3454"),
		"hint": "Nói cho có nhịp: khi vòng ngoài co khít, vuốt theo mũi tên hoặc chạm nếu là chấm tròn.",
	}},
	# --- Kéo thả ---
	"Ngày khai trương": {"choice": 0, "type": "pick", "name": "Tiếp khách ngày khai trương", "cfg": {
		"title": "Ngày khai trương", "hint": "Khách gọi món nào, nhấc món đó kéo vào giỏ trước khi họ sốt ruột.",
		"ask": "Khách gọi: %s!", "bar": "Khách hài lòng", "who": "male-a", "floor": Color("f3d9b1"),
		"items": [
			["bánh mì", "food/bread"], ["bánh sừng bò", "food/croissant"], ["bánh kem", "food/cake-birthday"],
			["pizza", "food/pizza"], ["ly nước ngọt", "food/soda-glass"], ["tách trà", "food/cup-tea"],
			["dưa hấu", "food/watermelon"], ["chuối", "food/banana"], ["ổ bánh tròn", "food/loaf-round"],
		],
	}},
	"Hàng xóm khó tính": {"choice": 0, "type": "pick", "name": "Chọn quà sang nhà", "cfg": {
		"title": "Hàng xóm khó tính · Chọn quà", "hint": "Nhớ bác ấy thích gì, nhấc đúng món kéo vào giỏ quà.",
		"ask": "Bác ấy thích %s!", "bar": "Thiện cảm", "who": "male-g", "floor": Color("cfe3c1"), "stall": false, "wall": Color("dfeee0"),
		"items": [
			["bánh mì", "food/bread"], ["hũ mật ong", "food/honey"], ["táo", "food/apple"],
			["chai rượu vang", "food/wine-red"], ["tách trà", "food/cup-tea"], ["bánh kem", "food/cake-birthday"],
			["chuối", "food/banana"], ["dưa hấu", "food/watermelon"], ["chậu cây", "nature/pot_small"],
		],
	}},
	"Hỏa hoạn": {"choice": 1, "type": "pick", "name": "Cứu đồ quý", "cfg": {
		"title": "Hỏa hoạn · Cứu đồ quý", "hint": "Nghe gọi món nào, nhấc món đó kéo vào giỏ. Chậm là lửa lan.",
		"ask": "Cứu %s!", "bar": "Còn kịp", "who": "female-b", "floor": Color("e39a6b"), "stall": false,
		"items": [
			["chồng giấy tờ", "home/books"], ["máy tính", "home/laptop"], ["gấu bông", "home/bear"],
			["tivi cũ", "home/televisionVintage"], ["cây đèn", "home/lampRoundFloor"], ["chậu cây", "home/pottedPlant"],
			["thùng đồ", "home/cardboardBoxClosed"], ["màn hình", "home/computerScreen"], ["ghế đẩu", "home/stoolBar"],
		],
	}},
	# --- Nâng tạ, rót ---
	"Kết quả khám sức khỏe": {"choice": 0, "type": "lift", "name": "Tập lại từ đầu", "cfg": {
		"title": "Đổi lối sống · Tập đều", "hint": "Bác sĩ dặn tập đều. Giữ tay để nâng, nhả để hạ, ghìm thanh tạ trong vùng xanh.",
	}},
	"Phố đêm": {"choice": 1, "type": "pour", "name": "Vui có chừng", "cfg": {"title": "Phố đêm · Vui có chừng", "floor": Color("3b3454")}},
	# --- Lật thẻ nhớ ---
	"Bài kiểm tra đầu tiên": {"choice": 1, "type": "memory", "name": "Nhớ bài cho kỹ", "cfg": {"title": "Bài kiểm tra đầu tiên", "floor": Color("f3e2bd")}},
	"Kỳ thi học sinh giỏi": {"choice": 0, "type": "memory", "name": "Ôn thâu đêm", "cfg": {"title": "Thi học sinh giỏi · Ôn thâu đêm", "floor": Color("3b3454")}},
	"Mùa thi cử": {"choice": 0, "type": "memory", "name": "Học đều từng ngày", "cfg": {"title": "Mùa thi · Học đều", "floor": Color("cfe3c1")}},
	"Ngã rẽ lớp 9": {"choice": 0, "type": "memory", "name": "Dồn sức ôn thi", "cfg": {"title": "Lớp 9 · Dồn sức vào học", "floor": Color("cfe3c1")}},
	"Ngã rẽ sau tốt nghiệp": {"choice": 0, "type": "memory", "name": "Luyện thi đại học", "cfg": {"title": "Luyện thi đại học", "floor": Color("d8d3ee")}},
	"Học bổng": {"choice": 0, "type": "memory", "name": "Soạn hồ sơ học bổng", "cfg": {
		"title": "Học bổng · Soạn hồ sơ", "floor": Color("d8d3ee"),
		"hint": "Nhớ từng loại giấy tờ nằm ở đâu. Sau đó chạm để lật, ghép từng cặp trước khi hết hạn nộp.", "bar": "Hạn nộp",
	}},
	"Tiền học phí": {"choice": 1, "type": "memory", "name": "Xin học bổng", "cfg": {
		"title": "Tiền học phí · Xin học bổng", "floor": Color("d8d3ee"),
		"hint": "Nhớ từng loại giấy tờ nằm ở đâu. Sau đó chạm để lật, ghép từng cặp trước khi hết hạn nộp.", "bar": "Hạn nộp",
	}},
	"Chuyển việc vì AI": {"choice": 0, "type": "memory", "name": "Học kỹ năng mới", "cfg": {"title": "Học dùng AI", "floor": Color("c7e6ee")}},
	"Làn sóng công nghệ mới": {"choice": 0, "type": "memory", "name": "Nắm bắt cho nhanh", "cfg": {"title": "Công nghệ mới · Học ngay", "floor": Color("c7e6ee")}},
	# --- Thương lượng ---
	"Chiếc xe đạp": {"choice": 1, "type": "haggle", "name": "Năn nỉ bố mẹ", "cfg": {
		"title": "Chiếc xe đạp · Năn nỉ bố mẹ", "bar": "Bố mẹ còn nghe", "who": "male-e", "floor": Color("f3e2bd"),
		"hint": "Kéo thanh để hứa bao nhiêu điểm mười, buông tay để chốt. Hứa ít quá bố mẹ không chịu, hứa nhiều quá bố mẹ không tin.",
		"terms": ["Điểm mười", "Ngày rửa bát", "Giờ đi ngủ"], "lo": 1.0, "hi": 30.0, "unit": "",
	}},
	"Lớp học thêm": {"choice": 2, "type": "haggle", "name": "Xin mẹ cho nghỉ", "cfg": {
		"title": "Lớp học thêm · Xin mẹ", "bar": "Mẹ còn nghe", "who": "female-d", "floor": Color("f3e2bd"),
		"terms": ["Số buổi học", "Giờ tự học", "Điểm cam kết"], "lo": 1.0, "hi": 10.0, "unit": "",
	}},
	"Chủ nợ gõ cửa": {"choice": 0, "type": "haggle", "name": "Hẹn trả góp", "cfg": {
		"title": "Chủ nợ gõ cửa · Hẹn trả góp", "bar": "Chủ nợ còn nghe", "who": "male-f", "floor": Color("cfc7e0"),
		"terms": ["Trả mỗi tháng", "Số tháng", "Tiền trả trước"], "lo": 1.0, "hi": 20.0, "unit": "triệu",
	}},
	"Lời mời làm việc ở xa": {"choice": 2, "type": "haggle", "name": "Đòi thêm điều kiện", "cfg": {
		"title": "Việc ở xa · Đòi thêm điều kiện", "who": "female-e", "floor": Color("c7e6ee"),
		"terms": ["Lương", "Trợ cấp nhà", "Ngày phép"], "lo": 10.0, "hi": 60.0, "unit": "",
	}},
	"Cơ hội thăng tiến": {"choice": 2, "type": "haggle", "name": "Mặc cả làm từ xa", "cfg": {
		"title": "Thăng tiến · Mặc cả làm từ xa", "who": "male-a", "floor": Color("c7e6ee"),
		"terms": ["Ngày ở nhà", "Chỉ tiêu", "Lương"], "lo": 0.0, "hi": 20.0, "unit": "",
	}},
	"Đòi nợ cuối cùng": {"choice": 0, "type": "haggle", "name": "Thương lượng giảm lãi", "cfg": {
		"title": "Món nợ cuối · Giảm lãi", "bar": "Chủ nợ còn nghe", "who": "male-f", "floor": Color("cfc7e0"),
		"terms": ["Lãi suất", "Kỳ hạn", "Trả trước"], "lo": 0.0, "hi": 24.0, "unit": "%",
	}},
	"Giá thuê nhà tăng": {"choice": 0, "type": "haggle", "name": "Mặc cả tiền nhà", "cfg": {
		"title": "Tiền nhà tăng · Mặc cả", "bar": "Chủ nhà còn nghe", "who": "female-f", "floor": Color("e6d2a4"),
		"terms": ["Tiền thuê", "Tiền cọc", "Thời hạn"], "lo": 3.0, "hi": 12.0, "unit": "triệu",
	}},
	"Hợp tác kinh doanh": {"choice": 0, "type": "haggle", "name": "Chốt hợp đồng chặt chẽ", "cfg": {
		"title": "Hợp tác · Chốt từng điều khoản", "bar": "Đối tác còn nghe", "who": "male-c", "floor": Color("c7e6ee"),
		"terms": ["Tỉ lệ góp vốn", "Chia lợi nhuận", "Quyền quyết định"], "lo": 10.0, "hi": 90.0, "unit": "%",
	}},
	# --- Tô theo nét ---
	"Tình đầu": {"choice": 0, "type": "trace", "name": "Viết thư tỏ tình", "cfg": {
		"title": "Tình đầu · Viết thư", "floor": Color("f7c6d0"), "ink": Color("d6336c"), "shapes": ["wave", "sign", "zigzag", "heart"],
	}},
	"Đêm cuối cấp": {"choice": 1, "type": "trace", "name": "Viết lưu bút", "cfg": {
		"title": "Đêm cuối cấp · Lưu bút", "floor": Color("3b3454"), "ink": Color("d6336c"), "shapes": ["sign", "wave", "spiral", "heart"],
	}},
	"Bạn thân chuyển trường": {"choice": 0, "type": "trace", "name": "Viết thư cho bạn", "cfg": {"title": "Bạn chuyển trường · Viết thư", "floor": Color("cfe3c1")}},
	"Lá thư chưa gửi": {"choice": 0, "type": "trace", "name": "Viết nốt lá thư", "cfg": {"title": "Lá thư chưa gửi", "floor": Color("e6d2a4"), "shapes": ["sign", "wave", "zigzag", "heart"]}},
	"Lời xin lỗi muộn": {"choice": 0, "type": "trace", "name": "Viết lời xin lỗi", "cfg": {"title": "Lời xin lỗi muộn", "floor": Color("e6d2a4"), "shapes": ["wave", "sign", "spiral", "heart"]}},
	"Dự án để đời": {"choice": 0, "type": "trace", "name": "Vẽ từng nét", "cfg": {
		"title": "Dự án để đời · Vẽ từng nét", "bar": "Cảm hứng", "floor": Color("d8d3ee"), "ink": Color("7c5cff"), "shapes": ["spiral", "zigzag", "heart", "sign"],
		"hint": "Đặt ngón tay ở chấm xanh rồi kéo dọc theo nét mờ tới hết. Lệch nét là tụt cảm hứng.",
	}},
	"Hợp đồng lớn": {"choice": 0, "type": "trace", "name": "Ký hợp đồng", "cfg": {
		"title": "Hợp đồng lớn · Đặt bút ký", "bar": "Tự tin", "floor": Color("c7e6ee"), "shapes": ["sign", "zigzag", "sign", "spiral"],
		"hint": "Đặt ngón tay ở chấm xanh rồi ký dọc theo nét mờ tới hết. Run tay lệch nét là mất tự tin.",
	}},
}


## Thao tác của từng kiểu game ở ba mức: dễ, vừa, khó.
const LEVELS := {
	"lift": ["Giữ và nhả để ghìm thanh tạ trong vùng xanh.", "Thêm: vùng xanh co dần trong mỗi hiệp.", "Thêm: tạ giật xuống bất ngờ, phải ghì lại ngay."],
	"pick": ["Nhấc đúng món, kéo vào giỏ.", "Thêm: nửa sau phải lấy hai món đúng thứ tự.", "Thêm: giữa lượt các món bị xô đổi chỗ."],
	"pour": ["Kéo lên để nghiêng chai, buông khi tới vạch.", "Thêm: vạch đích trôi lên xuống.", "Thêm: bị bạn nhậu huých tay làm chai nghiêng quá."],
	"balance": ["Kéo ngón tay để ghì lại vào vùng xanh.", "Thêm: thỉnh thoảng có cơn gió giật.", "Thêm: gió giật dày và mạnh hơn."],
	"beat": ["Chạm đúng nhịp.", "Thêm: vuốt trái hoặc phải theo mũi tên.", "Thêm: vuốt cả bốn hướng, không còn nhịp chạm."],
	"catch": ["Kéo nhân vật hứng quả, né đá.", "Thêm: gió thổi quả rơi xiên.", "Thêm: quả rơi nhanh bất chợt, nhiều đá hơn."],
	"memory": ["Nhớ vị trí 4 cặp thẻ rồi chạm lật từng cặp.", "Thêm: 6 cặp thẻ, xem trước ngắn hơn.", "Thêm: mỗi lần lật sai, hai thẻ úp đổi chỗ."],
	"haggle": ["Kéo thanh ra giá, buông để chốt, dò theo lời họ.", "Thêm: chần chừ lâu là họ sốt ruột.", "Thêm: mỗi lần hụt, họ đổi ý một chút."],
	"trace": ["Kéo ngón tay dọc theo nét mờ.", "Thêm: tờ giấy đung đưa.", "Thêm: nét phía trước bị che, chỉ thấy một đoạn ngắn."],
	"run": ["Vuốt trái, phải để đổi làn tránh đá.", "Thêm: khúc gỗ, vuốt lên để nhảy.", "Thêm: cành thấp, vuốt xuống để cúi."],
}


static func find(event_id: String, choice: int) -> Dictionary:
	var d: Dictionary = DEFS.get(event_id, {})
	return d if (not d.is_empty() and d.choice == choice) else {}


## Tỉ lệ thắng nếu gieo xúc xắc: P(U(1,100) + cộng thêm > ngưỡng).
static func dice_chance(life: Life, roll: Dictionary) -> float:
	return clampf((100.0 - float(roll.th) + life.roll_bonus(roll)) / 100.0, 0.0, 1.0)


## Độ dễ của mini game bám theo tỉ lệ thắng của xúc xắc: 45% là khó nhất, 90% là dễ nhất.
static func ease_for(life: Life, roll: Dictionary) -> float:
	return clampf((dice_chance(life, roll) - 0.45) / 0.45, 0.0, 1.0)


static func tier(ease_k: float) -> String:
	return "Khó" if ease_k < 0.34 else ("Vừa" if ease_k < 0.67 else "Dễ")


static func make(def: Dictionary, ease_k: float, hero_look := "male-d") -> MiniGame:
	var g: MiniGame
	match def.type:
		"lift": g = LiftGame.new()
		"pick": g = PickGame.new()
		"pour": g = PourGame.new()
		"balance": g = BalanceGame.new()
		"catch": g = CatchGame.new()
		"run": g = RunGame.new()
		"memory": g = MemoryGame.new()
		"haggle": g = HaggleGame.new()
		"trace": g = TraceGame.new()
		_: g = BeatGame.new()
	g.cfg = def.cfg
	g.ease_k = ease_k
	g.hero_look = hero_look
	return g
