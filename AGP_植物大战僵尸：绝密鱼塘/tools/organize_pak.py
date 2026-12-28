"""Organize the desktop PAK locally. Run with Python 3.13+ and Pillow."""
from __future__ import annotations

import argparse
import csv
import hashlib
import io
import json
import ntpath
import re
import struct
import xml.etree.ElementTree as ET
from collections import Counter, defaultdict
from pathlib import Path, PurePosixPath

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
PAK = ROOT / "main.pak"
OUT = ROOT / "原版解包素材"
LEGACY_OUT = ROOT / "植物大战僵尸素材库" / OUT.name
if not OUT.exists() and LEGACY_OUT.is_dir():
    OUT = LEGACY_OUT
RAW = "00_原始文件"
CATEGORIES = [
    "01_植物", "02_僵尸", "03_戴夫", "04_场景背景", "05_UI界面", "06_道具",
    "07_粒子特效", "08_动画数据", "09_音效", "10_音乐", "11_字体与文本", "12_配置",
]
IMAGE = {".png", ".jpg", ".gif"}


def read_archive(data):
    # PopCap PC PAK v0. Format reference: https://github.com/nathaniel-daniel/popcap-pak-rs
    stream = io.BytesIO(data.translate(bytes(i ^ 0xf7 for i in range(256))))
    if stream.read(8) != struct.pack("<II", 0xbac04ac0, 0):
        raise ValueError("不是支持的 PC PAK v0 文件")
    sizes, seen = {}, set()
    while (flag := stream.read(1)) != b"\x80":
        if flag != b"\x00":
            raise ValueError("目录表损坏")
        name = stream.read(stream.read(1)[0]).decode("gb18030").replace("\\", "/")
        if name.casefold() in seen or any(
            p in ("", ".", "..") or p.endswith((" ", ".")) or ntpath.isreserved(p)
            for p in name.split("/")
        ):
            raise ValueError(f"不安全或重名的路径 {name!r}")
        seen.add(name.casefold())
        sizes[name] = struct.unpack("<IQ", stream.read(12))[0]
    if stream.tell() + sum(sizes.values()) != len(data):
        raise ValueError("目录表与文件长度不符")
    return {k: stream.read(size) for k, size in sizes.items()}


def write_or_check(relative, data, check):
    dest = OUT / relative
    if not dest.resolve().is_relative_to(OUT):
        raise ValueError(f"路径越界 {dest}")
    if check or dest.exists():
        if dest.read_bytes() != data:
            raise ValueError(f"文件内容不同，已保留本地版本 {dest}")
    else:
        dest.parent.mkdir(parents=True, exist_ok=True)
        with dest.open("xb") as f:
            f.write(data)


def csv_bytes(header, rows):
    buf = io.StringIO(newline="")
    writer = csv.writer(buf)
    writer.writerow(header)
    writer.writerows(rows)
    return buf.getvalue().encode("utf-8-sig")


def read_text(data):
    try:
        return data.decode("utf-8-sig")
    except UnicodeDecodeError:
        return data.decode("gb18030")


def image_key(path):
    return path.rsplit(".", 1)[0].lower()


def masks_for(files, images):
    # Only use equal-sized pairs. Some trailing underscores are standalone sprites.
    pairs = {}
    for key, path in images.items():
        if path.lower().endswith(".jpg") and key + "_" in images:
            pairs[path] = images[key + "_"]
    xml = ET.fromstring(files["properties/resources.xml"])
    for node in xml.iter("Image"):
        if "alphagrid" in node.attrib:
            base = images["images/" + node.attrib["path"].lower()]
            pairs[base] = images["images/" + node.attrib["alphagrid"].lower()]
    return pairs


def decode_sprite(files, name, mask):
    with Image.open(io.BytesIO(files[name])) as im:
        dims = im.size
        im.load()
        if not mask:
            return files[name], dims
        with Image.open(io.BytesIO(files[mask])) as plane:
            if plane.size != dims:
                raise ValueError(f"蒙版尺寸不一致 {name} {mask}")
            result = im.convert("RGB")
            result.putalpha(plane.convert("RGB").getchannel("B"))
            buf = io.BytesIO()
            result.save(buf, format="PNG")
            return buf.getvalue(), dims


def animation_index(files, images):
    result = {}
    for name, data in files.items():
        if not name.lower().endswith(".reanim"):
            continue
        root = ET.fromstring(b"<root>" + data + b"</root>")
        parts, missing, labels = set(), set(), []
        for elem in root.iter("i"):
            if elem.text:
                stem = elem.text.lower().removeprefix("image_reanim_")
                path = images.get("reanim/" + stem) or images.get("images/" + stem)
                if path:
                    parts.add(path)
                else:
                    missing.add(elem.text)
        for track in root.iter("track"):
            label = track.findtext("name") or ""
            if label.startswith("anim_"):
                labels.append(label)
        result[name] = dict(fps=float(root.findtext("fps")),
                            frames=max(len(t.findall("t")) for t in root.iter("track")),
                            labels=labels, parts=sorted(parts), missing=sorted(missing))
    return result


PLANTS = dict(item.split("=") for item in """
peashooter=豌豆射手 peashootersingle=豌豆射手 sunflower=向日葵 cherrybomb=樱桃炸弹 wallnut=坚果
potatomine=土豆地雷 snowpea=寒冰射手 chomper=大嘴花 puffshroom=小喷菇 sunshroom=阳光菇
fumeshroom=大喷菇 gravebuster=墓碑吞噬者 hypnoshroom=魅惑菇 scaredyshroom=胆小菇 iceshroom=寒冰菇
doomshroom=毁灭菇 lilypad=睡莲 squash=窝瓜 threepeater=三线射手 tanglekelp=缠绕水草
jalapeno=火爆辣椒 caltrop=地刺 torchwood=火炬树桩 tallnut=高坚果 seashroom=海蘑菇
plantern=路灯花 cactus=仙人掌 blover=三叶草 splitpea=裂荚射手 starfruit=杨桃 pumpkin=南瓜头
magnetshroom=磁力菇 cabbagepult=卷心菜投手 pot=花盆 cornpult=玉米投手 garlic=大蒜
umbrellaleaf=叶子保护伞 marigold=金盏花 melonpult=西瓜投手 gatlingpea=机枪射手 twinsunflower=双子向日葵
gloomshroom=忧郁菇 cattail=香蒲 wintermelon=冰瓜 goldmagnet=吸金磁 spikerock=地刺王
cobcannon=玉米加农炮 imitater=模仿者 coffeebean=咖啡豆
""".split())
ZOMBIES = dict(item.split("=") for item in """
backup=伴舞 dancer=舞王 disco=迪斯科 jackson=舞王 balloon=气球 bobsled=雪橇小队
boss=僵王博士 bossdriver=僵王博士 bungi=蹦极 catapult=投石车 charred=焦黑
digger=矿工 dolphinrider=海豚骑士 flag=旗帜 flagpole=旗帜 football=橄榄球 gargantuar=巨人
imp=小鬼 jackbox=小丑盒 ladder=梯子 paper=读报 pogo=跳跳 polevaulter=撑杆跳
snorkle=潜水 yeti=雪人 zamboni=冰车 zambonidriver=冰车 duckytube=鸭子救生圈
bucket=铁桶 cone=路障 screendoor=铁栅门 credits=片尾 surprise=惊吓
""".split())


def group_by_prefix(stem, rules, default):
    for label, prefixes in rules:
        if stem.startswith(tuple(prefixes.split())):
            return label
    return default


def sprite_group(folder, s):
    first, _, rest = s.partition("_")
    if first == "crazydave":
        return 3, group_by_prefix(rest, [
            ("剧情僵尸", "zombie"), ("头部与表情", "head beard blink eye mouth pot"),
            ("手臂与手指", "handing innerarm innerhand innerfinger outerarm outerhand outerfinger"),
        ], "身体与腿脚")
    if s.startswith(("credits_", "zombie_credits_")):
        return 5, "片尾"
    if first in PLANTS and folder == "reanim":
        return 1, PLANTS[first]
    if first == "zombatar" or first in {"accessories", "eyewear", "facialhair", "hair", "hats", "tidbits"}:
        return 2, "大头贴/" + group_by_prefix(s.removeprefix("zombatar_"), [
            ("眼镜", "eyewear"), ("胡须", "facialhair fhair"), ("发型", "hair"),
            ("帽子", "hats"), ("服装", "clothes"), ("配饰", "accessor tidbits"),
        ], "底图与控件")
    if first == "zombie" or s.startswith(("zombiedancer", "lawnmoweredzombie")):
        part = re.sub(r"\d+$", "", rest.split("_")[0])
        return 2, "舞王" if first == "zombiedancerhead" else ZOMBIES.get(part, "普通与共用")
    if s.startswith(("shovel", "rake", "icon_rake", "hammer")):
        return 6, "铲子与工具"
    if s.startswith(("sun1", "sun2", "sun3", "coin", "diamond", "moneybag")) or s == "sun":
        return 6, "阳光与货币"
    if s.startswith(("lawnmower", "poolcleaner", "roofcleaner", "icon_poolcleaner", "icon_roofcleaner")):
        return 6, "防线清扫车"
    if s.startswith(("treefood", "watering", "zengarden", "zen_", "fertilizer", "bug_spray", "phonograph",
                     "taco", "chocolate", "present", "carkeys", "stinky", "sprout", "anim_sprout")):
        return 6, "花园与消耗品"
    if s.startswith(("pool", "aquarium", "water", "wave", "whitewater", "splash", "rain")):
        return 4, "泳池与水面"
    if s.startswith(("background", "sod", "ground")):
        return 4, "关卡与草坪"
    if s.startswith(("tree", "leaf")):
        return 4, "智慧树"
    if s.startswith(("tombstone", "crater", "dirt", "fog", "night_grave", "rocksmall", "ice", "plantshadow")):
        return 4, "地表与环境"
    if s.startswith(("fire", "projectile", "pea_", "puff", "portal", "spotlight", "digger_", "melonpult_",
                     "wintermelon_", "cobcannon_", "bungee", "z.")) or s == "z":
        return 7, "投射物与特效"
    return 5, group_by_prefix(s, [
        ("种子卡与资源栏", "seed packet sunbank imitaterseed conveyor"),
        ("图鉴", "almanac"), ("商店", "store zenshop"),
        ("主菜单与加载", "selector loadbar popcap pvz_logo titlescreen quickplay"),
        ("战场提示", "start flagmeter finalwave zombieswon textfade"),
        ("对话与信件", "zombienote zombiefinal plantspeech"), ("通用控件", "button options dialog editbox lock"),
        ("成就与奖励", "acheesements achievements award trophy minigame sunflow"),
    ], "小游戏与其他")


def classify(name):
    path = PurePosixPath(name)
    folder, s = path.parts[0], path.name.lower().split(".")[0]
    if folder == "sounds":
        if path.suffix == ".mo3" or s in {"winmusic", "losemusic", "zombiesonyourlawn", "finalfanfare"}:
            return 10, "原始音轨"
        return 9, group_by_prefix(s, [
            ("戴夫", "crazydave"), ("水域与天气", "water rain thunder pool dolphin zombiesplash zombie_entering zombaquarium"),
            ("种植与工具", "plant shovel seed digger grass dirt lawnmower fertilizer bugspray grave"),
            ("界面与拾取", "achievement button bleep buzzer pause coin points diamond prize money loading tap chime"),
            ("僵尸", "zombie groan lowgroan imp boss scream garg bungee ladder pogo pole newspaper dancer jack zamboni"),
        ], "战斗与环境")
    if folder in ("particles", "compiled") and "particles" in path.parts:
        return 7, "粒子贴图" if path.suffix in IMAGE else ("粒子编译文件" if folder == "compiled" else "粒子定义")
    if folder == "data" and path.suffix != ".xml":
        return 11, "字体图集" if path.suffix in IMAGE else "字形定义"
    if folder == "properties" and path.suffix == ".txt":
        return 11, "中文文本"
    if folder in ("properties", "data") or path.suffix == ".ini":
        return 12, folder
    cat, group = sprite_group(path.parent.name, s)
    if folder == "compiled" or path.suffix == ".reanim":
        return 8, CATEGORIES[cat - 1][3:] + "/" + ("编译文件" if folder == "compiled" else "动画源文件")
    return cat, group


PICKS = {
    "images/background3": "白天泳池", "images/background4": "夜间泳池",
    "images/pool_base": "泳池底图", "images/pool_base_night": "夜间池底",
    "reanim/crazydave": "戴夫动画", "reanim/crazydave_body1": "戴夫身体",
    "reanim/crazydave_head": "戴夫头部", "reanim/crazydave_outerarm": "戴夫手臂",
    "reanim/peashooter": "豌豆射手动画", "reanim/sunflower": "向日葵动画",
    "reanim/wallnut": "坚果动画", "reanim/zombie": "普通僵尸动画",
    "images/shovel_hi_res": "高清铲子", "images/shovelbank": "铲子槽", "images/seedbank": "种子栏",
    "images/seeds": "种子卡", "images/projectilepea": "豌豆弹", "reanim/sun": "阳光动画",
    "images/pool_caustic_effect": "泳池波光", "images/waterdrop": "水滴",
    "reanim/splash": "水花动画", "sounds/shovel": "挖掘音效", "sounds/plant": "种植音效",
    "sounds/zombiesplash": "入水音效", "properties/lawnstrings": "汉化文本",
}
LABELS = {
    "images/background1": "白天草坪", "images/background2": "夜间草坪",
    "images/background5": "屋顶", "images/background6boss": "屋顶决战",
    "images/shovel": "铲子", "images/aquarium1": "水族馆", "images/pool": "池水",
    "sounds/coin": "拾取硬币", "sounds/rain": "雨声", "sounds/thunder": "雷声",
}


def make_catalog(files, check):
    images = {image_key(p): p for p in files if PurePosixPath(p).suffix.lower() in IMAGE}
    masks = masks_for(files, images)
    used_by = defaultdict(list)
    for base, plane in masks.items():
        used_by[plane].append(base)
    animations = animation_index(files, images)
    records = {}
    occupied = set()
    for path, blob in files.items():
        write_or_check(f"{RAW}/{path}", blob, check)
        if path in used_by:
            continue
        cat, group = classify(path)
        filename = PurePosixPath(path)
        key = image_key(path) if "." in filename.name else path.lower()
        dims = None
        mask = masks.get(path)
        data = blob
        if filename.suffix.lower() in IMAGE:
            data, dims = decode_sprite(files, path, mask)
            if mask:
                filename = filename.with_suffix(".png")
        if cat == 11 and group == "中文文本":
            data = read_text(blob).replace("\r\n", "\n").encode("utf-8-sig")
        if path == "properties/test":
            filename = PurePosixPath("汉化说明.txt")
        directory = f"{CATEGORIES[cat-1]}/{group}"
        target = f"{directory}/{filename.name}"
        if target.casefold() in occupied:
            target = f"{directory}/{path.split('/')[0]}__{filename.name}"
        if target.casefold() in occupied:
            raise ValueError(f"分类路径重复 {target}")
        occupied.add(target.casefold())
        write_or_check(target, data, check)
        label = PICKS.get(key, LABELS.get(key, ""))
        if path in animations and not label:
            _, role = sprite_group("reanim", filename.stem.lower())
            label = role.split("/")[0] + "动画"
        records[path] = dict(path=target, size=len(data), dims=dims, mask=mask, label=label,
                             pick=list(PICKS).index(key)+1 if key in PICKS else 0)
    for path, animation in animations.items():
        records[path]["anim"] = animation
        for part in animation["parts"]:
            records[part].setdefault("refs", []).append(path)
    return records, used_by, animations


def inventory(files, records, used_by):
    rows = []
    for name, blob in files.items():
        targets = used_by.get(name, [name])
        item = records[targets[0]]
        out = " | ".join(records[t]["path"] for t in targets)
        action = "保留原格式"
        if name in used_by:
            action = "透明蒙版"
        elif item["mask"]:
            action = "合成透明 PNG"
        elif item["path"].startswith("11_字体与文本/中文文本/"):
            action = "UTF-8"
        w, h = item["dims"] or ("", "")
        rows.append([name, len(blob), hashlib.sha256(blob).hexdigest(), out, action,
                     item["mask"] or "", w, h, item["label"]])
    return csv_bytes(["包内路径", "原始字节", "原始 SHA256", "分类路径", "处理方式", "关联蒙版", "宽", "高", "检索标签"], rows)


def animation_table(records, animations):
    rows = []
    for src, info in animations.items():
        rows.append([src, records[src]["path"], info["fps"], info["frames"],
                     " | ".join(info["labels"]), len(info["parts"]),
                     " | ".join(records[p]["path"] for p in info["parts"]), " | ".join(info["missing"])])
    return csv_bytes(["动画源", "分类路径", "帧率", "时间轴帧数", "动画轨道标签", "贴图数", "依赖贴图路径", "缺失引用"], rows)


def guide(digest, files, records, used_by, animations):
    counts = Counter(d["path"].split("/")[0] for d in records.values())
    merged = sum(bool(d["mask"]) for d in records.values())
    refs = sum(len(a["parts"]) for a in animations.values())
    missing = sum(len(a["missing"]) for a in animations.values())
    picks = sorted((r for r in records.values() if r["pick"]), key=lambda d: d["pick"])
    lines = [
        "# 绝密鱼塘 · 原版素材索引", "",
        "[打开离线浏览器](浏览素材.html)　[全量清单](素材清单.csv)　[动画与贴图依赖](动画索引.csv)", "",
        f"原包共 {len(files):,} 个文件。分类目录有 {len(records):,} 项，其中 {merged} 张透明 PNG 使用了 "
        f"{len(used_by)} 张独立蒙版。原始目录保留了全部蒙版及底图。", "",
        "## 鱼塘常用素材", "",
    ]
    for item in picks:
        lines.append(f"- [{item['label']}](<{item['path']}>)")
    lines.extend(["", "## 分类目录", "", "| 目录 | 文件数 |", "| --- | ---: |"])
    for cat in CATEGORIES:
        if counts[cat]:
            lines.append(f"| [{cat}]({cat}/) | {counts[cat]} |")
    lines.extend([
        "", "## 查找与使用", "",
        "- 直接打开「浏览素材.html」。可搜中文分类、英文文件名或动画标签。点开动画查看关联贴图，点开贴图可反查动画。",
        "- 分类按用途和文件名整理。共用贴图只在分类区保存一份，动画依赖以源文件中的引用为准。遇到同名冲突，后一个文件加来源目录前缀。",
        "- 蒙版根据同名 JPG 与尾部下划线配对，并读取资源清单中指定的共享蒙版。不同尺寸的 editbox.gif 与 editbox_.gif 分开保留。",
        "- 中文文本副本已转为 UTF-8。字体图集、字形定义和原始文本仍可从原始目录查找。",
        f"- 已解析 {len(animations)} 份 .reanim 动画，按动画去重后有 {refs:,} 条贴图关联，未匹配 {missing} 条。"
        "带 anim_ 前缀的轨道可能表示动作、局部图层或装备开关。",
        "- Godot 可直接导入分类区的 PNG、JPG 与 OGG。使用分层动画前还需转换轨道、变换和播放区间。"
        "浏览器展示依赖贴图，不模拟游戏运行时的装配逻辑。", "",
        "## 原始文件与复核", "",
        f"[完整目录]({RAW}/) 中的文件可按素材清单中的包内路径和 SHA256 核对。"
        "原包随仓库同步，本目录仅在本机保留。请将需要的素材单独选入工程。", "",
        f"main.pak SHA256  {digest}", "",
        "在项目目录使用安装了 Pillow 的 Python 3.13 或以上版本执行 "
        + chr(96) + "python tools/organize_pak.py --check" + chr(96) + " 可复核所有输出。", "",
    ])
    return "\n".join(lines).encode("utf-8")


def browser(records):
    template = Path(__file__).with_name("asset_browser.html").read_text(encoding="utf-8")
    payload = json.dumps(records, ensure_ascii=False, separators=(",", ":")).replace("<", "\\u003c")
    return template.replace("<!--CATALOG-->", payload).encode("utf-8")


def main():
    parser = argparse.ArgumentParser(description="解包并按用途分类，原始文件及分类文件均不覆盖")
    parser.add_argument("--check", action="store_true", help="只读复核原始文件、分类区与索引")
    args = parser.parse_args()
    data = PAK.read_bytes()
    digest = hashlib.sha256(data).hexdigest()
    files = read_archive(data)
    records, used_by, animations = make_catalog(files, args.check)
    write_or_check("素材清单.csv", inventory(files, records, used_by), args.check)
    write_or_check("动画索引.csv", animation_table(records, animations), args.check)
    index = guide(digest, files, records, used_by, animations)
    # 旧版说明的同步策略不同，保留已生成的索引，其他内容仍逐字节核对。
    existing = OUT / "素材索引.md"
    if existing.is_file():
        legacy = index.replace("原包随仓库同步，本目录仅在本机保留。".encode(),
                               "原包和本目录仅在本机保留。".encode())
        if existing.read_bytes() == legacy:
            index = legacy
    write_or_check("素材索引.md", index, args.check)
    write_or_check("浏览素材.html", browser(records), args.check)
    print("复核通过" if args.check else "整理完成", OUT)
    print(f"原始 {len(files)}，分类 {len(records)}，动画 {len(animations)}，"
          f"未匹配引用 {sum(len(a['missing']) for a in animations.values())}")
    print("SHA256", digest)


if __name__ == "__main__":
    main()
