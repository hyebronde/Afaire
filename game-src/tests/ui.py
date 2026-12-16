import asyncio
from playwright.async_api import async_playwright
URL='http://localhost:8790/'
async def run(p,w,h,tag):
    b=await p.chromium.launch(); pg=await b.new_page(viewport={'width':w,'height':h},device_scale_factor=2,has_touch=(w<600))
    errs=[]; pg.on('pageerror',lambda e:errs.append(str(e))); pg.on('console',lambda m: m.type=='error' and errs.append(m.text))
    await pg.goto(URL); await pg.evaluate('localStorage.clear()'); await pg.reload(); await pg.wait_for_selector('body.ready'); await pg.wait_for_timeout(2500)
    shot=lambda n: pg.screenshot(path=f'/home/claude/preview/idle_{tag}_{n}.png')
    await shot('1start')
    await pg.wait_for_selector('#adopt.on'); await pg.fill('#adopt-name','โมจิ'); await pg.click('#adopt-go'); await pg.wait_for_timeout(500)   # everyone adopts a dog first
    assert await pg.evaluate('!!__game.g.my')
    await pg.evaluate('__game.g.last -= 10*60000'); await pg.wait_for_timeout(600)
    await pg.click('#coin-park',force=True); await pg.wait_for_timeout(300)
    m=await pg.evaluate('__game.g.money'); assert m>=1700, m
    await pg.evaluate("__game.act('zone:park')"); await pg.wait_for_timeout(400)  # park zone sheet
    await shot('2park')
    await pg.click('#sheet-close'); await pg.wait_for_timeout(300)
    await pg.evaluate("__game.act('build')"); await pg.wait_for_timeout(300)
    assert await pg.evaluate('__game.g.cafe')
    await pg.evaluate("__game.act('zone:cafe')"); await pg.wait_for_timeout(400); await shot('3cafe')
    await pg.click('#sheet-close'); await pg.wait_for_timeout(300)
    await pg.click('#b-todo'); await pg.wait_for_timeout(400); await shot('4todo')
    await pg.click('[data-act^="claim:"]'); await pg.wait_for_timeout(300); await pg.click('#sheet-close'); await pg.wait_for_timeout(300)
    await pg.evaluate('__game.g.story.readyAt = Date.now()-1'); await pg.click('#s-story'); await pg.wait_for_timeout(400); await shot('5story')
    await pg.click('[data-act="choose:1"]'); await pg.wait_for_timeout(300)
    m1=await pg.evaluate('__game.g.money'); await pg.reload(); await pg.wait_for_selector('body.ready'); m2=await pg.evaluate('__game.g.money'); assert m1==m2,(m1,m2)
    await pg.wait_for_timeout(8000); await shot('6later')
    print(tag,'OK errors:',errs); await b.close()
async def main():
    async with async_playwright() as p:
        await run(p,390,844,'phone'); await run(p,1280,800,'desk')
asyncio.run(main())
