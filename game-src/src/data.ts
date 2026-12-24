// Paw Parku — game tables (v3: the park grows in 8 levels, Blender clay art)
export const SAVE_KEY = 'pawparku.save';
export const SAVE_VERSION = 4;                        // 4: everyone restarts (Dec 2026 price cut)
export const START_MONEY = 1500;
export const OFFLINE_CAP_MIN = 8 * 60;      // coins pile up for at most 8 hours
export const PRICE = .72;                              // every price is 28% below the original table (20% cut, then 10% more in v32)
export const CAFE_BUILD = Math.round(700 * PRICE / 10) * 10;
export const BASE_SAT = 45;

// ---- park levels: each level opens one more slice of the outer lawn
export const PARK_MAX = 12;
export const PARK_COST = [0, 0, 3000, 7000, 14000, 24000, 38000, 58000, 90000, 140000, 210000, 320000, 480000].map(c => Math.round(c * PRICE / 10) * 10); // index = level to reach
export const PARK_CENTER = { x: 0, y: .56 };
export const INNER_R = 8.6, OUTER_R = 16.4;
// angle ranges in degrees, counter-clockwise from +x (east); a1 may be below a0 for a slice that crosses east
export const SECTORS: { lv: number; a0: number; a1: number; name: string }[] = [
  { lv: 1, a0: 20, a1: 80, name: 'มุมคาเฟ่' },
  { lv: 2, a0: 235, a1: 300, name: 'ลานทางเข้า' },
  { lv: 3, a0: 330, a1: 20, name: 'ลานวิ่งฝั่งตะวันออก' },
  { lv: 4, a0: 80, a1: 150, name: 'ลานบ้านพัก' },
  { lv: 5, a0: 150, a1: 235, name: 'ลานบ่อโคลน' },
  { lv: 6, a0: 300, a1: 330, name: 'ลานสระว่ายน้ำ' },
];
export const PARK_UNLOCK: Record<number, string> = {
  2: 'ลานทางเข้า · ชุดม้านั่ง · รั้วกระโดด · หมาใหม่ Kuri, Puff',
  3: 'ลานวิ่ง · ที่ลาดสามเหลี่ยม · เสาซิกแซก · ทีมทำความสะอาด · หมาใหม่ Pico, Coco',
  4: 'ลานบ้านพัก · ห่วงยางกระโดด · เปิดทางสู่ลานคาเฟ่ · หมาใหม่ Jack, Grey',
  5: 'ลานบ่อโคลน · บ่อโคลน · อุโมงค์ · โซนอาบน้ำ · หมาใหม่ Butter',
  6: 'ลานสระ · สระว่ายน้ำหมา · เปิดลู่วิ่งแข่ง · หมาใหม่ Dot, Snow',
  7: 'ของเล่นทั่วสนาม · โซนพี่เลี้ยง · หมาใหม่ Oreo',
  8: 'ไฟประดับและงานเทศกาลสวน · เปิดลานน้ำ',
  9: 'รายได้สนามเพิ่ม · ปูทางสู่ลานฝึก agility',
  10: 'เปิดลานฝึก agility · พื้นที่ใหม่ทางซ้ายบน',
  11: 'รายได้สนามเพิ่ม · ปูทางสู่ลานเทศกาล',
  12: 'เปิดลานเทศกาล · พื้นที่ใหม่ด้านบน',
};
// the kingdom around the main park (positions from the Blender scene)
export const AREAS = [
  { key: 'cafe', name: 'ลานคาเฟ่', c: [31, 22], h: [9, 7], lv: 4 },
  { key: 'race', name: 'ลู่วิ่งแข่ง', c: [38, -8], h: [15, 10], lv: 6 },
  { key: 'water', name: 'ชายหาด', c: [-36, -6], h: [11, 8], lv: 8 },
  { key: 'agility', name: 'สนามแข่งอจิลิตี้', c: [-32, 24], h: [10, 7], lv: 10 },
  { key: 'festival', name: 'ลานเทศกาล', c: [0, 37], h: [12, 7], lv: 12 },
] as const;

export type ZoneKey = 'park' | 'cafe';
export interface ItemDef { key: string; zone: ZoneKey; name: string; icon: string; base: number; per: number; max: number; cost0: number; sat: number[]; startLv: number; needZoneLv?: number; needPark?: number; note?: string; building?: boolean; area?: string; piece?: string }
// income (฿/min) at level L = base + per*(L-1) when L ≥ 1; cost to reach level L+1 = cost0 * 1.7^L
export const ITEMS: ItemDef[] = [
  { key: 'water',  zone: 'park', name: 'น้ำพุน้ำดื่ม',      icon: '💧', base: 6,  per: 3,  max: 3, cost0: 150, sat: [6, 2, 2], startLv: 0 },
  { key: 'bench',  zone: 'park', name: 'ม้านั่งเจ้าของ',     icon: '🪑', base: 5,  per: 3,  max: 3, cost0: 200, sat: [4, 2, 2], startLv: 0, note: 'เจ้าของนั่งพักได้' },
  { key: 'shade',  zone: 'park', name: 'ร่มกันแดด',        icon: '⛱️', base: 4,  per: 2,  max: 3, cost0: 450, sat: [8, 2, 2], startLv: 0, note: 'หมาวิ่งเหนื่อยแล้วมีที่หลบแดด' },
  { key: 'quiet',  zone: 'park', name: 'พุ่มไม้มุมสงบ',     icon: '🌿', base: 3,  per: 2,  max: 3, cost0: 250, sat: [6, 2, 2], startLv: 0, note: 'หมาขี้ตกใจมีที่พัก' },
  { key: 'seats',  zone: 'park', name: 'ชุดม้านั่งริมทางเข้า', icon: '🪑', base: 8, per: 4, max: 3, cost0: 1200, sat: [4, 2, 2], startLv: 0, needPark: 2, note: 'Lv.2 ได้อีกสองชุด' },
  { key: 'hurdle', zone: 'park', name: 'รั้วกระโดด',        icon: '🚧', base: 10, per: 5,  max: 3, cost0: 1500, sat: [3, 1, 1], startLv: 0, needPark: 2 },
  { key: 'aframe', zone: 'park', name: 'ที่ลาดสามเหลี่ยม',   icon: '🔺', base: 14, per: 6,  max: 3, cost0: 2500, sat: [3, 1, 1], startLv: 0, needPark: 3 },
  { key: 'weave',  zone: 'park', name: 'เสาซิกแซก',        icon: '🎏', base: 16, per: 7,  max: 3, cost0: 4000, sat: [3, 1, 1], startLv: 0, needPark: 3 },
  { key: 'clean',  zone: 'park', name: 'ทีมทำความสะอาด',    icon: '🧹', base: 25, per: 10, max: 3, cost0: 6000, sat: [6, 2, 2], startLv: 0, needPark: 3, building: true, note: 'สนามสะอาด เจ้าของพอใจ' },
  { key: 'tire',   zone: 'park', name: 'ห่วงยางกระโดด',     icon: '⭕', base: 18, per: 8,  max: 3, cost0: 5000, sat: [3, 1, 1], startLv: 0, needPark: 4 },
  { key: 'tunnel', zone: 'park', name: 'อุโมงค์ให้รอด',      icon: '🌀', base: 22, per: 9,  max: 3, cost0: 7000, sat: [3, 1, 1], startLv: 0, needPark: 5 },
  { key: 'mud',    zone: 'park', name: 'บ่อโคลน',          icon: '🟤', base: 30, per: 12, max: 3, cost0: 9000, sat: [5, 1, 1], startLv: 0, needPark: 5, note: 'หมาตัวเลอะ ถ้ายังไม่มีโซนอาบน้ำความพอใจ −2' },
  { key: 'bath',   zone: 'park', name: 'อาบน้ำและตัดขน',     icon: '🛁', base: 45, per: 15, max: 3, cost0: 15000, sat: [8, 2, 2], startLv: 0, needPark: 5, building: true },
  { key: 'pool',   zone: 'park', name: 'สระว่ายน้ำหมา',     icon: '🏊', base: 45, per: 18, max: 3, cost0: 16000, sat: [6, 2, 2], startLv: 0, needPark: 6 },
  { key: 'toys',   zone: 'park', name: 'ของเล่นทั่วสนาม',    icon: '🎾', base: 20, per: 8,  max: 3, cost0: 10000, sat: [3, 1, 1], startLv: 0, needPark: 7 },
  { key: 'sitter', zone: 'park', name: 'โซนพี่เลี้ยง',       icon: '🏠', base: 70, per: 25, max: 3, cost0: 40000, sat: [8, 2, 2], startLv: 0, needPark: 7, building: true },
  { key: 'lights', zone: 'park', name: 'ไฟประดับงานเทศกาล',  icon: '✨', base: 40, per: 15, max: 3, cost0: 25000, sat: [8, 2, 2], startLv: 0, needPark: 8 },
  { key: 'brew',   zone: 'cafe', name: 'เครื่องชงกาแฟ',     icon: '☕', base: 15, per: 8,  max: 5, cost0: 320, sat: [5, 1, 1, 1, 1], startLv: 1, note: 'คาเฟ่ Lv.3 ขึ้นไปเปลี่ยนจากรถเข็นเป็นร้าน' },
  { key: 'table',  zone: 'cafe', name: 'โต๊ะไม้กับเก้าอี้',   icon: '🍵', base: 6,  per: 4,  max: 5, cost0: 150, sat: [2, 1, 1, 1, 1], startLv: 0 },
  { key: 'menu',   zone: 'cafe', name: 'ป้ายเมนู',          icon: '📜', base: 4,  per: 3,  max: 3, cost0: 120, sat: [1, 1, 1], startLv: 0 },
  { key: 'snack',  zone: 'cafe', name: 'ตู้ขนม',            icon: '🍰', base: 12, per: 8,  max: 3, cost0: 600, sat: [3, 1, 1], startLv: 0, needZoneLv: 4 },
];
// ---- pieces of the outer areas: the ground opens with the park level, then each piece is bought and levelled on its own
// [piece key, name, icon, weight (price and income scale), note]
const AREA_PIECES: Record<string, { lv: number; cost: number; inc: number; list: [string, string, string, number, string?][] }> = {
  cafe: { lv: 4, cost: 2400, inc: 14, list: [['shop', 'ร้านกาแฟใหญ่', '🏠', 2, 'เจ้าของแวะซื้อกาแฟ'], ['tables1', 'โต๊ะร่ม ชุดที่ 1', '⛱️', 1, 'เจ้าของนั่งชิลได้'], ['tables2', 'โต๊ะร่ม ชุดที่ 2', '⛱️', 1.2, 'เจ้าของนั่งชิลได้'], ['tables3', 'โต๊ะร่ม ชุดที่ 3', '⛱️', 1.4, 'เจ้าของนั่งชิลได้'], ['kiosk', 'ร้านขนมหมา', '🦴', 1.6]] },
  race: { lv: 6, cost: 7000, inc: 26, list: [['arch', 'ซุ้มเส้นชัย', '🏁', 1, 'มีแล้วหมาเริ่มแข่งวิ่ง'], ['stand', 'อัฒจันทร์', '🏟️', 1.6, 'เจ้าของนั่งเชียร์ได้'], ['flag', 'เสาธง', '🚩', .7]] },
  water: { lv: 8, cost: 12000, inc: 38, list: [['umbrellas', 'ร่มกับผ้าเช็ดตัว', '⛱️', 1], ['palms', 'ต้นมะพร้าว', '🌴', 1.1], ['guard', 'เก้าอี้ไลฟ์การ์ด', '🛟', 1.2], ['castle', 'ปราสาททราย', '🏰', 1.3], ['boat', 'เรือยาง', '🚤', 1.6, 'หมางีบบนเรือได้'], ['floats', 'ห่วงยาง บอล และแพ', '🛟', 1.4]] },
  agility: { lv: 10, cost: 20000, inc: 52, list: [['hurdles', 'รั้วกระโดด', '🚧', 1, 'หมาวิ่งเฉพาะด่านที่มีแล้ว'], ['tunnel', 'อุโมงค์', '🌀', 1.1], ['weave', 'เสาซิกแซก', '🎏', 1.2], ['tire', 'ห่วงกระโดด', '⭕', 1.2], ['aframe', 'ที่ลาดสามเหลี่ยม', '🔺', 1.3], ['walk', 'สะพานไต่', '🌉', 1.3], ['seesaw', 'กระดานหก', '⚖️', 1.4], ['tent', 'เต็นท์', '⛺', 1], ['board', 'ป้ายจับเวลา', '⏱️', 1.2], ['stand', 'อัฒจันทร์', '🏟️', 1.5]] },
  festival: { lv: 12, cost: 34000, inc: 75, list: [['stage', 'เวทีกับที่นั่ง', '🎤', 1.6], ['treat', 'ร้านขนม', '🍪', 1], ['paint', 'ร้านวาดรูป', '🎨', 1.1], ['sticks', 'ตู้ Stick library', '🪵', 1], ['pit', 'บ่อบอล', '🟡', 1.4, 'หมาลงเล่นบ่อบอลได้'], ['wheel', 'ชิงช้าสวรรค์', '🎡', 2], ['lights', 'โคมไฟ', '🏮', .9]] },
};
for (const [area, A] of Object.entries(AREA_PIECES)) for (const [piece, name, icon, w, note] of A.list)
  ITEMS.push({ key: `${area}_${piece}`, zone: 'park', name, icon, base: Math.round(A.inc * w), per: Math.round(A.inc * w * .6), max: 3, cost0: Math.round(A.cost * w / 100) * 100, sat: [2, 1, 1], startLv: 0, needPark: A.lv, area, piece, note });
export const areaItems = (area: string) => ITEMS.filter(i => i.area === area);

export const ZONES: Record<ZoneKey, { name: string; icon: string }> = {
  park: { name: 'สนามหญ้า', icon: '🌳' },
  cafe: { name: 'คาเฟ่เจ้าของ', icon: '☕' },
};

// ---- dogs (16) and the park level they start visiting at
export type DogKey = 'rocky' | 'ruby' | 'mochi' | 'latte' | 'bento' | 'nam' | 'shiba' | 'pom' | 'chihuahua' | 'poodle' | 'jack' | 'schnauzer' | 'frenchie' | 'dalmatian' | 'husky' | 'collie2'
  | 'maple' | 'bean' | 'cream' | 'sushi' | 'kuro' | 'cotton' | 'pepper' | 'smoky' | 'cinnamon' | 'choco' | 'pug' | 'muttbrown' | 'shihtzu' | 'labrador' | 'bangkaew' | 'maltese' | 'yorkie' | 'muttspot' | 'bichon' | 'minpin' | 'papillon' | 'cavalier' | 'samoyed' | 'akita' | 'chowchow' | 'malamute';
export type DogStyle = 'ball' | 'edge' | 'quiet' | 'wander';
export interface DogProfile { key: DogKey; name: string; breed: string; style: DogStyle; likes: string; likeItem?: string; minPark: number; owner: string }
export const DOGS: Record<DogKey, DogProfile> = {
  rocky:     { key: 'rocky', name: 'Rocky', breed: 'บอร์เดอร์คอลลี่ บลูเมิล', style: 'ball', likes: 'วิ่งไล่ลูกบอล', likeItem: 'aframe', minPark: 1, owner: 'พี่ต้น' },
  ruby:      { key: 'ruby', name: 'Ruby', breed: 'ดัชชุน', style: 'edge', likes: 'ดมเลียบขอบสนาม', likeItem: 'tunnel', minPark: 1, owner: 'พี่มายด์' },
  mochi:     { key: 'mochi', name: 'โมจิ', breed: 'หมาไทยหลังอาน', style: 'quiet', likes: 'พักมุมสงบ', likeItem: 'quiet', minPark: 1, owner: 'คุณยายพร' },
  latte:     { key: 'latte', name: 'Latte', breed: 'โกลเด้น รีทรีฟเวอร์', style: 'wander', likes: 'เล่นน้ำ', likeItem: 'pool', minPark: 1, owner: 'น้องแพร' },
  bento:     { key: 'bento', name: 'เบนโตะ', breed: 'คอร์กี้', style: 'wander', likes: 'หาเพื่อนเล่น', likeItem: 'toys', minPark: 1, owner: 'พี่บีม' },
  nam:       { key: 'nam', name: 'น้ำ', breed: 'บีเกิ้ล', style: 'edge', likes: 'ดมกลิ่นใหม่', likeItem: 'mud', minPark: 1, owner: 'พี่ฟาติมา' },
  shiba:     { key: 'shiba', name: 'Kuri', breed: 'ชิบะ', style: 'wander', likes: 'นั่งข้างเจ้าของ', likeItem: 'seats', minPark: 2, owner: 'พี่เคน' },
  pom:       { key: 'pom', name: 'Puff', breed: 'ปอมเมอเรเนียน', style: 'wander', likes: 'ของเล่นชิ้นเล็ก', likeItem: 'toys', minPark: 2, owner: 'พี่ฝน' },
  chihuahua: { key: 'chihuahua', name: 'Pico', breed: 'ชิวาวา', style: 'edge', likes: 'มุดอุโมงค์', likeItem: 'tunnel', minPark: 3, owner: 'น้องใบเตย' },
  poodle:    { key: 'poodle', name: 'Coco', breed: 'พุดเดิ้ล', style: 'ball', likes: 'วิ่งซิกแซก', likeItem: 'weave', minPark: 3, owner: 'พี่จูน' },
  jack:      { key: 'jack', name: 'Jack', breed: 'แจ็ครัสเซลล์', style: 'ball', likes: 'กระโดดรั้ว', likeItem: 'hurdle', minPark: 4, owner: 'พี่ภูมิ' },
  schnauzer: { key: 'schnauzer', name: 'Grey', breed: 'ชนาวเซอร์', style: 'quiet', likes: 'มุมสงบ', likeItem: 'quiet', minPark: 4, owner: 'คุณลุงชาญ' },
  frenchie:  { key: 'frenchie', name: 'Butter', breed: 'เฟรนช์บูลด็อก', style: 'wander', likes: 'ลุยบ่อโคลน', likeItem: 'mud', minPark: 5, owner: 'พี่แอน' },
  dalmatian: { key: 'dalmatian', name: 'Dot', breed: 'ดัลเมเชียน', style: 'ball', likes: 'ว่ายน้ำ', likeItem: 'pool', minPark: 6, owner: 'พี่โจ' },
  husky:     { key: 'husky', name: 'Snow', breed: 'ไซบีเรียน ฮัสกี้', style: 'ball', likes: 'กระโดดห่วง', likeItem: 'tire', minPark: 6, owner: 'พี่ก้อง' },
  collie2:   { key: 'collie2', name: 'Oreo', breed: 'บอร์เดอร์คอลลี่ ขาวดำ', style: 'ball', likes: 'ที่ลาดและเสาซิกแซก', likeItem: 'aframe', minPark: 7, owner: 'พี่นิดา' },
  bean:      { key: 'bean', name: 'ถั่วดำ', breed: 'ดัชชุน ดำแทน', style: 'edge', likes: 'ดมกลิ่นตามพุ่มไม้', likeItem: 'quiet', minPark: 2, owner: 'พี่หมอก' },
  maple:     { key: 'maple', name: 'Maple', breed: 'บอร์เดอร์คอลลี่ เรดเมิล', style: 'ball', likes: 'วิ่งไล่ลูกบอล', likeItem: 'hurdle', minPark: 3, owner: 'น้องมิว' },
  sushi:     { key: 'sushi', name: 'ซูชิ', breed: 'คอร์กี้ ขาวดำ', style: 'wander', likes: 'นั่งข้างเจ้าของ', likeItem: 'seats', minPark: 3, owner: 'น้องต้นกล้า' },
  cream:     { key: 'cream', name: 'ครีม', breed: 'โกลเด้น สีครีม', style: 'wander', likes: 'เล่นน้ำ', likeItem: 'water', minPark: 4, owner: 'คุณแนน' },
  cotton:    { key: 'cotton', name: 'สำลี', breed: 'ปอมเมอเรเนียน ขาว', style: 'quiet', likes: 'นอนใต้ร่ม', likeItem: 'shade', minPark: 4, owner: 'น้องปาล์ม' },
  kuro:      { key: 'kuro', name: 'Kuro', breed: 'ชิบะ ดำแทน', style: 'wander', likes: 'มุดอุโมงค์', likeItem: 'tunnel', minPark: 5, owner: 'พี่โอ๊ต' },
  pepper:    { key: 'pepper', name: 'พริกไทย', breed: 'พุดเดิ้ล ดำ', style: 'ball', likes: 'วิ่งซิกแซก', likeItem: 'weave', minPark: 6, owner: 'พี่ดาว' },
  smoky:     { key: 'smoky', name: 'Smoky', breed: 'เฟรนช์บูลด็อก สีเทา', style: 'quiet', likes: 'อาบน้ำ', likeItem: 'bath', minPark: 7, owner: 'คุณป้าศรี' },
  cinnamon:  { key: 'cinnamon', name: 'อบเชย', breed: 'ฮัสกี้ สีแดง', style: 'ball', likes: 'ว่ายน้ำ', likeItem: 'pool', minPark: 7, owner: 'พี่บอล' },
  choco:     { key: 'choco', name: 'ช็อกโก', breed: 'ชิวาวา ช็อกโกแลต', style: 'edge', likes: 'ของเล่นชิ้นเล็ก', likeItem: 'toys', minPark: 8, owner: 'น้องข้าวหอม' },
  pug: { key: 'pug', name: 'บัตเตอร์', breed: 'ปั๊ก', style: 'quiet', likes: 'งีบในร่ม', likeItem: 'shade', minPark: 2, owner: 'ป้าจุ๋ม' },
  muttbrown: { key: 'muttbrown', name: 'ข้าวตัง', breed: 'พันทาง สีน้ำตาล', style: 'wander', likes: 'เดินสำรวจทั่วสนาม', likeItem: 'tunnel', minPark: 2, owner: 'ลุงสมชาย' },
  shihtzu: { key: 'shihtzu', name: 'ขนมปัง', breed: 'ชิสุ', style: 'quiet', likes: 'นั่งบนม้านั่งกับเจ้าของ', likeItem: 'seats', minPark: 3, owner: 'คุณนิด' },
  labrador: { key: 'labrador', name: 'บราวนี่', breed: 'ลาบราดอร์', style: 'ball', likes: 'คาบลูกบอลกลับมา', likeItem: 'pool', minPark: 3, owner: 'พี่เก่ง' },
  bangkaew: { key: 'bangkaew', name: 'ข้าวปุ้น', breed: 'บางแก้ว', style: 'edge', likes: 'เฝ้าขอบสนาม', likeItem: 'hurdle', minPark: 4, owner: 'น้าแดง' },
  maltese: { key: 'maltese', name: 'สำลี', breed: 'มอลทีส', style: 'quiet', likes: 'อาบน้ำหอมๆ', likeItem: 'bath', minPark: 4, owner: 'น้องมุก' },
  yorkie: { key: 'yorkie', name: 'ยอยอ', breed: 'ยอร์คเชียร์', style: 'edge', likes: 'วิ่งดมกลิ่นใหม่', likeItem: 'toys', minPark: 5, owner: 'พี่ฝ้าย' },
  muttspot: { key: 'muttspot', name: 'จุดจุด', breed: 'พันทาง ดำด่าง', style: 'wander', likes: 'ลุยโคลน', likeItem: 'mud', minPark: 5, owner: 'พี่โจ้' },
  bichon: { key: 'bichon', name: 'มาร์ชแมลโลว์', breed: 'บิชอง', style: 'wander', likes: 'กระโดดดึ๋งๆ', likeItem: 'tire', minPark: 6, owner: 'น้องเฟิร์น' },
  minpin: { key: 'minpin', name: 'พริกไทย', breed: 'มินิพินเชอร์', style: 'ball', likes: 'วิ่งเร็วจี๋', likeItem: 'weave', minPark: 6, owner: 'พี่เอ็ม' },
  papillon: { key: 'papillon', name: 'ผีเสื้อ', breed: 'ปาปิยอง', style: 'edge', likes: 'ลอดอุโมงค์', likeItem: 'tunnel', minPark: 7, owner: 'คุณแก้ว' },
  cavalier: { key: 'cavalier', name: 'ชาไทย', breed: 'คาวาเลียร์', style: 'quiet', likes: 'ให้คนลูบหัว', likeItem: 'seats', minPark: 7, owner: 'ป้าหน่อย' },
  samoyed: { key: 'samoyed', name: 'หิมะ', breed: 'ซามอยด์', style: 'wander', likes: 'ยิ้มให้ทุกคน', likeItem: 'water', minPark: 9, owner: 'พี่ไอซ์' },
  akita: { key: 'akita', name: 'ฮาจิ', breed: 'อากิตะ', style: 'quiet', likes: 'รอเจ้าของอย่างสงบ', likeItem: 'quiet', minPark: 9, owner: 'คุณตาประยูร' },
  chowchow: { key: 'chowchow', name: 'หมีพูห์', breed: 'เชาเชา', style: 'quiet', likes: 'นอนกลิ้งในร่ม', likeItem: 'shade', minPark: 10, owner: 'พี่ปุ๊ก' },
  malamute: { key: 'malamute', name: 'วูล์ฟ', breed: 'อลาสกัน มาลามิวท์', style: 'ball', likes: 'ลากของเล่นชิ้นใหญ่', likeItem: 'aframe', minPark: 11, owner: 'พี่ภูมิ' },
};
export const DOG_ORDER = Object.keys(DOGS) as DogKey[];

// ---- to-do: worked through in order, three shown at a time
export interface TodoDef { id: string; text: string; reward: number; icon: string }
export const TODOS: TodoDef[] = [
  { id: 'collect', text: 'แตะเหรียญเหนือสนามเพื่อเก็บเงิน', reward: 100, icon: '🪙' },
  { id: 'cafe', text: 'สร้างคาเฟ่เจ้าของ', reward: 200, icon: '☕' },
  { id: 'water', text: 'วางน้ำพุน้ำดื่ม', reward: 150, icon: '💧' },
  { id: 'brew2', text: 'อัปเครื่องชงกาแฟเป็น Lv.2', reward: 200, icon: '☕' },
  { id: 'shade', text: 'วางร่มกันแดด', reward: 300, icon: '⛱️' },
  { id: 'park2', text: 'ขยายสนามเป็น Lv.2', reward: 1000, icon: '🌳' },
  { id: 'sat70', text: 'ความพอใจถึง 70', reward: 600, icon: '😊' },
  { id: 'cafe4', text: 'คาเฟ่ถึง Lv.4', reward: 800, icon: '🏡' },
  { id: 'park4', text: 'ขยายสนามเป็น Lv.4', reward: 3000, icon: '🌳' },
  { id: 'rate300', text: 'รายได้ถึง ฿300/นาที', reward: 4000, icon: '📈' },
  { id: 'park6', text: 'ขยายสนามเป็น Lv.6', reward: 8000, icon: '🌳' },
  { id: 'park8', text: 'ขยายสนามครบ Lv.8', reward: 20000, icon: '🎉' },
];

// ---- newbie missions: the first ten minutes, one list, a big bonus at the end
export interface NewbieDef { id: string; text: string; reward: number; icon: string }
export const NEWBIE: NewbieDef[] = [
  { id: 'nb_collect', text: 'แตะเหรียญเหนือสนามเพื่อเก็บเงิน', reward: 200, icon: '🪙' },
  { id: 'nb_help', text: 'แตะงานด่วน ให้ {name} ไปช่วย', reward: 400, icon: '🐶' },
  { id: 'nb_cafe', text: 'สร้างคาเฟ่เจ้าของ', reward: 500, icon: '☕' },
  { id: 'nb_park2', text: 'ขยายสนามเป็น Lv.2', reward: 500, icon: '🌳' },
  { id: 'nb_lost', text: 'ลากหมาหลงทางกลับไปหาเจ้าของ', reward: 500, icon: '🧭' },
];
export const NEWBIE_BONUS = 2000;

// ---- daily missions: three a day, reward = minutes of the current income
export interface DailyDef { id: string; text: string; goal: number; mins: number; icon: string }
export const DAILY: DailyDef[] = [
  { id: 'd_collect', text: 'เก็บเหรียญ 5 ครั้ง', goal: 5, mins: 10, icon: '🪙' },
  { id: 'd_visit', text: 'ต้อนรับหมา 3 ตัว', goal: 3, mins: 10, icon: '🐶' },
  { id: 'd_upgrade', text: 'อัปของ 2 ครั้ง', goal: 2, mins: 15, icon: '⬆️' },
  { id: 'd_sat', text: 'ความพอใจถึง 70', goal: 70, mins: 15, icon: '😊' },
  { id: 'd_play', text: 'แตะดูหมา 3 ตัว', goal: 3, mins: 10, icon: '👆' },
  { id: 'd_sit', text: 'ให้เจ้าของนั่งม้านั่ง 2 คน', goal: 2, mins: 15, icon: '🪑' },
];
export const DAILY_BONUS_MIN = 30;

// ---- stories: one per park level, each opens when the park reaches it
export interface Choice { text: string; icon: string; cost?: number; buy?: string; needItem?: string; waitMin: number; note: string }
export interface Episode { text: string; choices: Choice[] }
export interface Story { key: string; title: string; dog: DogKey; minPark: number; reward: number; eps: Episode[] }
const thanks = (n: number): Choice[] => [{ text: 'รับคำขอบคุณ', icon: '💛', waitMin: 0, note: `ได้ ฿${n.toLocaleString('en-US')} และความพอใจ +3` }];
export const STORIES: Story[] = [
  { key: 'ruby', title: 'เรื่องของ Ruby', dog: 'ruby', minPark: 1, reward: 500, eps: [
    { text: 'Ruby ตกใจเสียงรถขยะทุกเช้า ช่วงนี้ไม่ยอมเดินเข้าสวน เจ้าของถามว่าเราช่วยอะไรได้บ้าง', choices: [
      { text: 'วางพุ่มไม้กันเสียงที่มุมสงบ', icon: '🌿', buy: 'quiet', waitMin: 2, note: 'ซื้อพุ่มไม้มุมสงบ · ตอนต่อไปใน 2 นาที' },
      { text: 'แนะนำให้มาช่วงบ่ายที่เงียบกว่า', icon: '🕐', waitMin: 5, note: 'ฟรี · ตอนต่อไปใน 5 นาที' }] },
    { text: 'Ruby กล้าเดินเข้ามาแล้ว แต่ยังไม่กล้าเล่นกับหมาตัวใหญ่ เจ้าของอยากให้มีเพื่อนตัวเล็กเล่นด้วย', choices: [
      { text: 'ชวนเบนโตะ (คอร์กี้) มาเล่นด้วย', icon: '🐕', waitMin: 3, note: 'ฟรี · ตอนต่อไปใน 3 นาที' },
      { text: 'ให้ขนมรางวัลจากคาเฟ่', icon: '🍪', cost: 80, needItem: 'brew', waitMin: 1, note: '฿80 · ต้องมีคาเฟ่ · ตอนต่อไปใน 1 นาที' }] },
    { text: 'วันนี้ Ruby วิ่งเล่นกับเบนโตะจนหูปลิว เจ้าของบอกว่านี่คือสวนที่ Ruby ชอบที่สุด', choices: thanks(500) }] },
  { key: 'kuri', title: 'เรื่องของ Kuri', dog: 'shiba', minPark: 2, reward: 2000, eps: [
    { text: 'Kuri ชิบะไม่ยอมให้ใครจับ เดินหนีทุกคน เจ้าของอยากได้ที่นั่งเงียบๆ ให้ Kuri ค่อยๆ คุ้นกับสวน', choices: [
      { text: 'วางชุดม้านั่งริมทางเข้า', icon: '🪑', buy: 'seats', waitMin: 3, note: 'ซื้อชุดม้านั่ง · ตอนต่อไปใน 3 นาที' },
      { text: 'ให้เจ้าของพามาตอนเช้าๆ', icon: '🌅', waitMin: 10, note: 'ฟรี · ตอนต่อไปใน 10 นาที' }] },
    { text: 'วันนี้ Kuri นั่งข้างม้านั่งใต้ร่ม แล้วยอมให้ Puff มาดมหาง', choices: thanks(2000) }] },
  { key: 'pico', title: 'เรื่องของ Pico', dog: 'chihuahua', minPark: 3, reward: 4000, eps: [
    { text: 'Pico ตัวเล็กนิดเดียว กลัวหมาตัวใหญ่วิ่งชน เจ้าของถามว่ามีที่ให้ Pico ได้วิ่งเล่นบ้างไหม', choices: [
      { text: 'สร้างเสาซิกแซก ให้วิ่งหลบไปมา', icon: '🎏', buy: 'weave', waitMin: 3, note: 'ซื้อเสาซิกแซก · ตอนต่อไปใน 3 นาที' },
      { text: 'ให้เล่นใกล้เจ้าของก่อน', icon: '🤲', waitMin: 10, note: 'ฟรี · ตอนต่อไปใน 10 นาที' }] },
    { text: 'Pico วิ่งลอดเสาซิกแซกเร็วกว่าทุกตัว หมาตัวใหญ่ยังตามไม่ทัน', choices: thanks(4000) }] },
  { key: 'clean', title: 'สนามเริ่มรก', dog: 'jack', minPark: 4, reward: 6000, eps: [
    { text: 'หมาเยอะขึ้น สนามเริ่มมีขนกับใบไม้เต็มไปหมด พี่ภูมิเจ้าของ Jack บ่นว่ารองเท้าเลอะ', choices: [
      { text: 'จ้างทีมทำความสะอาด', icon: '🧹', buy: 'clean', waitMin: 3, note: 'สร้างทีมทำความสะอาด · ตอนต่อไปใน 3 นาที' },
      { text: 'ขอให้เจ้าของช่วยกันเก็บ', icon: '🙏', waitMin: 15, note: 'ฟรี · ตอนต่อไปใน 15 นาที' }] },
    { text: 'สนามสะอาดเอี่ยม Jack กระโดดรั้วโชว์เจ้าของทั้งเช้า', choices: thanks(6000) }] },
  { key: 'butter', title: 'เรื่องของ Butter', dog: 'frenchie', minPark: 5, reward: 9000, eps: [
    { text: 'Butter ลุยบ่อโคลนทุกวันจนตัวเลอะ พี่แอนบอกว่ารถเลอะไปหมด', choices: [
      { text: 'เปิดโซนอาบน้ำและตัดขน', icon: '🛁', buy: 'bath', waitMin: 3, note: 'สร้างโซนอาบน้ำ · ตอนต่อไปใน 3 นาที' },
      { text: 'เช็ดตัวให้ก่อนกลับ', icon: '🧻', waitMin: 15, note: 'ฟรี · ตอนต่อไปใน 15 นาที' }] },
    { text: 'Butter อาบน้ำเสร็จหอมฟุ้ง แล้วก็วิ่งกลับไปลุยโคลนอีกรอบ', choices: thanks(9000) }] },
  { key: 'snow', title: 'เรื่องของ Snow', dog: 'husky', minPark: 6, reward: 14000, eps: [
    { text: 'อากาศร้อนมาก Snow ฮัสกี้นอนแผ่ไม่ยอมวิ่ง พี่ก้องกลัวว่า Snow จะไม่สบาย', choices: [
      { text: 'สร้างสระว่ายน้ำหมา', icon: '🏊', buy: 'pool', waitMin: 3, note: 'ซื้อสระว่ายน้ำ · ตอนต่อไปใน 3 นาที' },
      { text: 'ให้พักใต้ร่มก่อน', icon: '⛱️', waitMin: 15, note: 'ฟรี · ตอนต่อไปใน 15 นาที' }] },
    { text: 'Snow กระโดดลงสระเป็นตัวแรก Dot กับ Latte ตามลงไปทันที', choices: thanks(14000) }] },
  { key: 'sitter', title: 'ฝากหมาทั้งวัน', dog: 'collie2', minPark: 7, reward: 20000, eps: [
    { text: 'เจ้าของหลายคนต้องไปทำงานทั้งวัน อยากฝาก Oreo กับเพื่อนๆ ไว้ที่สวน', choices: [
      { text: 'เปิดโซนพี่เลี้ยง', icon: '🏠', buy: 'sitter', waitMin: 3, note: 'สร้างโซนพี่เลี้ยง · ตอนต่อไปใน 3 นาที' },
      { text: 'รับฝากแค่ครึ่งวันก่อน', icon: '🕛', waitMin: 20, note: 'ฟรี · ตอนต่อไปใน 20 นาที' }] },
    { text: 'ตอนเย็นเจ้าของมารับ Oreo วิ่งกระโดดใส่ด้วยความดีใจ', choices: thanks(20000) }] },
  { key: 'fest', title: 'งานเทศกาลสวน', dog: 'rocky', minPark: 8, reward: 40000, eps: [
    { text: 'ทุกคนอยากจัดงานเทศกาลสวนหมาประจำปี ให้หมาทุกตัวมาพร้อมกัน', choices: [
      { text: 'ติดไฟประดับทั่วสวน', icon: '✨', buy: 'lights', waitMin: 3, note: 'ซื้อไฟประดับ · ตอนต่อไปใน 3 นาที' },
      { text: 'จัดงานเล็กๆ ก่อน', icon: '🎈', waitMin: 20, note: 'ฟรี · ตอนต่อไปใน 20 นาที' }] },
    { text: 'คืนนี้สวนสว่างไปทั้งป่า หมาทั้ง 16 ตัววิ่งเล่นกันจนดึก ขอบคุณที่ดูแลสวนนี้มาตลอด', choices: thanks(40000) }] },
];
export const STORY_SAT = 3;
