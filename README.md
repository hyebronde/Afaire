# Paw Parku (สนามหมาบ้านเรา) — Phase 1

เกมบริหารสวนหมาบนมือถือแนวตั้ง เขียนด้วย TypeScript + Canvas 2D, UI ภาษาไทย

## โครงสร้าง
- `src/data.ts` ตารางตัวเลขเกม (เงินตั้งต้น, คาเฟ่, หมา, แผนวันที่ 1)
- `src/sim.ts` ตรรกะเกมล้วน ไม่มี DOM (เวลา, ประตู, ออเดอร์, ปิดกะ, เซฟ)
- `src/main.ts` วาดฉาก กล้อง และหน้าจอ
- root ของ repo ไฟล์ที่เสิร์ฟจริง (`index.html`, `style.css`, `img/`, `js/` ที่คอมไพล์แล้ว)

## รันและทดสอบ
```
npx tsc            # คอมไพล์ game-src/src → js
node tests/sim.test.mjs   # ทดสอบระบบเกม 12 ข้อ
python3 tests/ui.py       # ทดสอบหน้าจอมือถือและจอกว้าง (Playwright, ต้องเปิด server ที่ public/ พอร์ต 8790)
```
ยังไม่ได้ตั้ง Vite ในเครื่องนี้ ไฟล์ใน root ของ repo ใช้ได้ทันทีบน GitHub Pages

## MEITI
เกมแยกอีกเกมใน repo นี้: ตัวเล่นอยู่ที่ `meiti/` ซอร์ส Godot อยู่ที่ `meiti-src/` ไม่เกี่ยวกับ Paw Parku
