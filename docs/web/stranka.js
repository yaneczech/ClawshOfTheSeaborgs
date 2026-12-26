// The teaser with one big button, short loops that only play where they can be seen, and the workshop.
const $ = id => document.getElementById(id), film = $("film"), play = $("play");
play.hidden = false; film.controls = false;
play.onclick = () => { play.hidden = true; film.controls = true; film.play(); film.focus(); };
film.onended = () => { film.load(); film.controls = false; play.hidden = false; };

const still = matchMedia("(prefers-reduced-motion: reduce)");
const watch = new IntersectionObserver(seen => {
	for (const one of seen) one.isIntersecting && !still.matches ? one.target.play().catch(() => {}) : one.target.pause();
}, { rootMargin: "80px" });
document.querySelectorAll("video.loop").forEach(one => watch.observe(one));

const shop = JSON.parse($("texts").textContent), picture = $("borg");
const now = { borg: "crab", module: "saw" };
const source = (borg, module) => shop.pictures + borg + "-" + module + ".webp";
function show() {
	const borg = shop.borgs[now.borg], module = shop.modules[now.module];
	const url = source(now.borg, now.module), next = new Image();
	next.src = url;
	next.decode().catch(() => {}).then(() => {
		if (url !== source(now.borg, now.module)) return;      // something else has been picked meanwhile
		picture.src = url;
		picture.alt = borg[0] + ", " + module[0];
		picture.classList.remove("snap"); void picture.offsetWidth; picture.classList.add("snap");
	});
	$("name").textContent = borg[0];
	const list = $("told");
	list.replaceChildren();
	for (const [title, text] of [[shop.own + borg[1], borg[2]], [shop.bang + borg[3], borg[4]], [shop.module + module[0], module[1]]]) {
		const dt = document.createElement("dt"), dd = document.createElement("dd");
		dt.textContent = title; dd.textContent = text; list.append(dt, dd);
	}
	document.querySelectorAll(".pick[data-of]").forEach(one => one.setAttribute("aria-pressed", now[one.dataset.of] === one.dataset.key));
}
document.querySelectorAll(".pick[data-of]").forEach(one => one.onclick = () => { now[one.dataset.of] = one.dataset.key; show(); });
$("mix").onclick = () => {
	const other = (all, but) => { const rest = Object.keys(all).filter(k => k !== but); return rest[Math.floor(Math.random() * rest.length)]; };
	now.borg = other(shop.borgs, now.borg); now.module = other(shop.modules, now.module); show();
};
show();
