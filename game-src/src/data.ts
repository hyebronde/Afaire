// Paw Parku — game tables (idle version)
export const SAVE_KEY = 'pawparku.save';
export const SAVE_VERSION = 2;
export const START_MONEY = 1500;
export const OFFLINE_CAP_MIN = 8 * 60;      // coins pile up for at most 8 hours
export const CAFE_BUILD = 700;

export type ZoneKey = 'park' | 'cafe';
export interface ItemDef { key: string; zone: ZoneKey; name: string; icon: string; base: number; per: number; max: number; cost0: number; sat: number[]; startLv: number; needZoneLv?: number; note?: string }
// income (฿/min) at level L = base + per*(L-1) when L ≥ 1; cost to reach level L+1 = cost0 * 1.7^L
export const ITEMS: ItemDef[] = [
  { key: 'lawn',  zone: 'park', name: 'ลานหญ้าวิ่งเล่น', icon: '🌱', base: 20, per: 10, max: 5, cost0: 250, sat: [0, 0, 2, 2, 2], startLv: 1, note: 'ขยายสนาม รับหมาได้มากขึ้น' },
  { key: 'water', zone: 'park', name: 'ถังน้ำดื่ม',      icon: '💧', base: 6,  per: 3,  max: 3, cost0: 150, sat: [6, 2, 2], startLv: 0 },
  { key: 'bench', zone: 'park', name: 'ม้านั่งเจ้าของ',   icon: '🪑', base: 5,  per: 3,  max: 3, cost0: 200, sat: [4, 2, 2], startLv: 0 },
  { key: 'shade', zone: 'park', name: 'ร่มกันแดด',      icon: '⛱️', base: 4,  per: 2,  max: 3, cost0: 450, sat: [8, 2, 2], startLv: 0, note: 'หมาวิ่งเหนื่อยแล้วมีที่หลบแดด' },
  { key: 'quiet', zone: 'park', name: 'พุ่มไม้มุมสงบ',   icon: '🌿', base: 3,  per: 2,  max: 3, cost0: 250, sat: [6, 2, 2], startLv: 0, note: 'หมาขี้ตกใจมีที่พัก' },
  { key: 'brew',  zone: 'cafe', name: 'เครื่องชงกาแฟ',   icon: '☕', base: 15, per: 8,  max: 5, cost0: 320, sat: [5, 1, 1, 1, 1], startLv: 1 },
  { key: 'table', zone: 'cafe', name: 'โต๊ะไม้กับเก้าอี้', icon: '🍵', base: 6,  per: 4,  max: 5, cost0: 150, sat: [2, 1, 1, 1, 1], startLv: 0 },
  { key: 'menu',  zone: 'cafe', name: 'ป้ายเมนู',        icon: '📜', base: 4,  per: 3,  max: 3, cost0: 120, sat: [1, 1, 1], startLv: 0 },
  { key: 'snack', zone: 'cafe', name: 'ตู้ขนม',          icon: '🍰', base: 12, per: 8,  max: 3, cost0: 600, sat: [3, 1, 1], startLv: 0, needZoneLv: 4 },
];
export const ZONES: Record<ZoneKey, { name: string; icon: string }> = {
  park: { name: 'สนามหญ้า', icon: '🌳' },
  cafe: { name: 'คาเฟ่เจ้าของ', icon: '☕' },
};
export const LOCKED_ZONES = [
  { name: 'อาบน้ำและตัดขน', icon: '🛁', cost: 1100 },
  { name: 'โซนพี่เลี้ยง', icon: '🧺', cost: 1400 },
  { name: 'ทีมทำความสะอาด', icon: '🧹', cost: 400 },
];
export const BASE_SAT = 45;

export type DogKey = 'rocky' | 'ruby' | 'mochi' | 'latte' | 'bento' | 'nam';
export interface DogProfile { key: DogKey; name: string; breed: string; heightM: number; style: 'ball' | 'edge' | 'quiet' | 'wander'; likes: string }
export const DOGS: Record<DogKey, DogProfile> = {
  rocky: { key: 'rocky', name: 'Rocky', breed: 'บอร์เดอร์คอลลี่ บลูเมิล', heightM: .66, style: 'ball', likes: 'วิ่งไล่ลูกบอล' },
  ruby:  { key: 'ruby',  name: 'Ruby',  breed: 'ดัชชุน', heightM: .30, style: 'edge', likes: 'ดมเลียบขอบสนาม' },
  mochi: { key: 'mochi', name: 'โมจิ',  breed: 'หมาไทย', heightM: .58, style: 'quiet', likes: 'พักมุมสงบ' },
  latte: { key: 'latte', name: 'Latte', breed: 'โกลเด้น รีทรีฟเวอร์', heightM: .70, style: 'wander', likes: 'เดินเล่นรอบสนาม' },
  bento: { key: 'bento', name: 'เบนโตะ', breed: 'คอร์กี้', heightM: .36, style: 'wander', likes: 'หาเพื่อนเล่น' },
  nam:   { key: 'nam',   name: 'น้ำ',    breed: 'บีเกิ้ล', heightM: .46, style: 'edge', likes: 'ดมกลิ่นใหม่' },
};
export const DOG_ORDER: DogKey[] = ['rocky', 'ruby', 'mochi', 'latte', 'bento', 'nam'];

// To-do: worked through in order, three shown at a time
export interface TodoDef { id: string; text: string; reward: number; icon: string }
export const TODOS: TodoDef[] = [
  { id: 'collect', text: 'แตะเหรียญเหนือสนามเพื่อเก็บเงิน', reward: 100, icon: '🪙' },
  { id: 'cafe', text: 'สร้างคาเฟ่เจ้าของ', reward: 200, icon: '☕' },
  { id: 'brew2', text: 'อัปเครื่องชงกาแฟเป็น Lv.2', reward: 200, icon: '☕' },
  { id: 'water', text: 'วางถังน้ำดื่ม', reward: 150, icon: '💧' },
  { id: 'sat70', text: 'ความพอใจถึง 70', reward: 300, icon: '😊' },
  { id: 'shade', text: 'วางร่มกันแดด', reward: 300, icon: '⛱️' },
  { id: 'ruby3', text: 'ให้ Ruby มาเที่ยว 3 ครั้ง', reward: 150, icon: '🐶' },
  { id: 'cafe4', text: 'คาเฟ่ถึง Lv.4', reward: 500, icon: '🏡' },
  { id: 'story', text: 'จบเรื่องของ Ruby', reward: 500, icon: '📖' },
  { id: 'rate60', text: 'รายได้ถึง ฿60/นาที', reward: 800, icon: '📈' },
];

// Story: Ruby, three episodes. Waits are in real minutes.
export interface Choice { text: string; icon: string; cost?: number; buy?: string; needItem?: string; waitMin: number; note: string }
export interface Episode { text: string; choices: Choice[] }
export const RUBY_STORY: Episode[] = [
  { text: 'Ruby ตกใจเสียงรถขยะทุกเช้า ช่วงนี้ไม่ยอมเดินเข้าสวน เจ้าของถามว่าเราช่วยอะไรได้บ้าง',
    choices: [
      { text: 'วางพุ่มไม้กันเสียงที่มุมสงบ', icon: '🌿', buy: 'quiet', waitMin: 2, note: 'ซื้อพุ่มไม้มุมสงบ · ตอนต่อไปใน 2 นาที' },
      { text: 'แนะนำให้มาช่วงบ่ายที่เงียบกว่า', icon: '🕐', waitMin: 5, note: 'ฟรี · ตอนต่อไปใน 5 นาที' },
    ] },
  { text: 'Ruby กล้าเดินเข้ามาแล้ว แต่ยังไม่กล้าเล่นกับหมาตัวใหญ่ เจ้าของอยากให้มีเพื่อนตัวเล็กเล่นด้วย',
    choices: [
      { text: 'ชวนเบนโตะ (คอร์กี้) มาเล่นด้วย', icon: '🐕', waitMin: 3, note: 'ฟรี · ตอนต่อไปใน 3 นาที' },
      { text: 'ให้ขนมรางวัลจากคาเฟ่', icon: '🍪', cost: 80, needItem: 'brew', waitMin: 1, note: '฿80 · ต้องมีคาเฟ่ · ตอนต่อไปใน 1 นาที' },
    ] },
  { text: 'วันนี้ Ruby วิ่งเล่นกับเบนโตะจนหูปลิว เจ้าของบอกว่านี่คือสวนที่ Ruby ชอบที่สุด',
    choices: [{ text: 'รับคำขอบคุณ', icon: '💛', waitMin: 0, note: 'ได้ ฿500 และความพอใจ +5' }] },
];
export const STORY_REWARD = 500, STORY_SAT = 5;
