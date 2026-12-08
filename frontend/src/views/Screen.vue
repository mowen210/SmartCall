<script setup>
import { computed, onMounted, onUnmounted, ref } from 'vue'
import { useRouter } from 'vue-router'
import Icon from '@/components/Icon.vue'
import TrendChart from '@/components/TrendChart.vue'
import Donut from '@/components/Donut.vue'
import { api } from '@/api'

const router = useRouter()
const now = ref(new Date())
let timer

const overview = ref({ kpi: {}, trend: [], recent: [], intentDist: [] })
const seats = ref([])
const lines = ref([])
const health = ref([])

async function load() {
  try {
    const [data, seatData, lineData, monitorData] = await Promise.all([
      api.overview('today'),
      api.callList('seats'),
      api.callList('lines'),
      api.resourceList('monitorApp'),
    ])
    overview.value = data || { kpi: {}, trend: [], recent: [], intentDist: [] }
    seats.value = Array.isArray(seatData) ? seatData : []
    lines.value = Array.isArray(lineData) ? lineData : []
    health.value = (Array.isArray(monitorData) ? monitorData : []).map((m) => ({
      name: m.app || m.name,
      value: m.status === '正常' ? '运行正常' : m.status,
      latency: '—',
      tone: m.status === '正常' ? 'green' : 'orange',
    }))
  } catch (error) {
    // 大屏在无通话数据时保持空态，不阻断时钟与导航
  }
}

onMounted(() => {
  timer = window.setInterval(() => (now.value = new Date()), 1000)
  load()
})
onUnmounted(() => window.clearInterval(timer))

const time = computed(() => now.value.toLocaleTimeString('zh-CN', { hour12: false }))
const date = computed(() => now.value.toLocaleDateString('zh-CN', { year: 'numeric', month: '2-digit', day: '2-digit', weekday: 'long' }))

const labels = computed(() => (overview.value.trend || []).map((d) => d.label || d.hour || ''))
const series = computed(() => [
  { name: '呼入', color: '#4ea1ff', values: (overview.value.trend || []).map((d) => d.inbound || 0) },
  { name: 'AI 接待', color: '#22d3ee', values: (overview.value.trend || []).map((d) => d.ai || 0) },
  { name: '呼出', color: '#34d399', values: (overview.value.trend || []).map((d) => d.outbound || 0) },
])

const kpis = computed(() => {
  const kpi = overview.value.kpi || {}
  const total = Number(kpi.total || 0)
  const ai = Number(kpi.ai || 0)
  const human = Number(kpi.human || 0)
  const avg = Number(kpi.avgDurationSec || 0)
  const online = seats.value.filter((s) => s.status !== '离线').length
  return [
    { label: '今日呼入总量', value: total.toLocaleString(), delta: '实时', icon: 'phone-incoming', tone: 'blue', bars: [22, 36, 30, 48, 42, 60, 54, 72, 66, 88] },
    { label: 'AI 接待占比', value: total ? ((ai / total) * 100).toFixed(1) + '%' : '0%', delta: ai + ' 通', icon: 'bot', tone: 'cyan', bars: [30, 34, 42, 38, 52, 50, 62, 58, 72, 76] },
    { label: '人工接待', value: human.toLocaleString(), delta: '实时', icon: 'headphones', tone: 'green', bars: [62, 66, 60, 70, 68, 74, 72, 80, 78, 84] },
    { label: '平均通话时长', value: `${String(Math.floor(avg / 60)).padStart(2, '0')}:${String(avg % 60).padStart(2, '0')}`, delta: '今日', icon: 'clock', tone: 'purple', bars: [60, 58, 62, 54, 56, 50, 52, 46, 48, 44] },
    { label: '当前在线坐席', value: `${online} / ${seats.value.length}`, delta: seats.value.length ? Math.round((online / seats.value.length) * 100) + '%' : '0%', icon: 'users', tone: 'orange', bars: [50, 55, 48, 60, 58, 66, 62, 70, 68, 75] },
  ]
})

const aiSummary = computed(() => {
  const kpi = overview.value.kpi || {}
  const total = Number(kpi.total || 0)
  const ai = Number(kpi.ai || 0)
  const human = Number(kpi.human || 0)
  return [
    { label: 'AI 接待占比', value: total ? Math.round((ai / total) * 100) + '%' : '0%' },
    { label: '人工接待', value: human },
    { label: '转人工率', value: total ? Math.round((human / total) * 100) + '%' : '0%' },
  ]
})

const live = computed(() => (overview.value.recent || []).slice(0, 6))
const topSeats = computed(() => [...seats.value].sort((a, b) => (b.calls || 0) - (a.calls || 0)).slice(0, 5))
const lineStats = computed(() => lines.value.slice(0, 4))

function goBack() {
  router.push('/analytics')
}

function toggleFullscreen() {
  if (!document.fullscreenElement) document.documentElement.requestFullscreen?.()
  else document.exitFullscreen?.()
}
</script>

<template>
  <div class="screen">
    <div class="screen-grid"></div>
    <div class="screen-glow g1"></div>
    <div class="screen-glow g2"></div>

    <header class="screen-header">
      <button class="ghost-btn" @click="goBack"><Icon name="arrow-left" :size="16" />返回分析页</button>
      <div class="screen-title">
        <img src="/logo.svg" alt="" />
        <div>
          <h1>SmartCall 运营数据大屏</h1>
          <p>AI 智能客服呼叫中心 · 实时运营监控</p>
        </div>
      </div>
      <div class="screen-right">
        <span class="live-pill"><span class="live-dot"></span>实时数据</span>
        <div class="clock">
          <strong>{{ time }}</strong>
          <span>{{ date }}</span>
        </div>
        <button class="ghost-btn icon" title="全屏" @click="toggleFullscreen"><Icon name="maximize" :size="16" /></button>
      </div>
    </header>

    <main class="screen-body">
      <section class="kpi-row">
        <div v-for="k in kpis" :key="k.label" class="panel kpi-card">
          <div class="kpi-head">
            <span class="kpi-ico" :class="k.tone"><Icon :name="k.icon" :size="17" /></span>
            <span class="kpi-name">{{ k.label }}</span>
          </div>
          <div class="kpi-val">{{ k.value }}</div>
          <div class="kpi-foot">
            <span class="kpi-delta">{{ k.delta }}</span>
            <span class="kpi-spark">
              <i v-for="(b, i) in k.bars" :key="i" :style="{ height: b + '%' }"></i>
            </span>
          </div>
        </div>
      </section>

      <section class="main-row">
        <div class="panel chart-panel">
          <div class="panel-head">
            <h3>通话量实时趋势</h3>
            <span class="panel-tag">24H</span>
          </div>
          <TrendChart :labels="labels" :series="series" :height="252" dark />
        </div>
        <div class="panel">
          <div class="panel-head">
            <h3>AI 意图分布</h3>
            <span class="panel-tag">TOP 6</span>
          </div>
          <div class="donut-body">
            <Donut :data="overview.intentDist || []" :size="140" center-label="AI 接待" center-value="实时" dark />
          </div>
          <div class="ai-summary">
            <div v-for="item in aiSummary" :key="item.label"><span>{{ item.label }}</span><strong>{{ item.value }}</strong></div>
          </div>
        </div>
      </section>

      <section class="bottom-row">
        <div class="panel live-panel">
          <div class="panel-head">
            <h3>实时通话</h3>
            <span class="panel-tag live">LIVE</span>
          </div>
          <div class="live-table">
            <div class="live-tr live-th">
              <span>号码</span><span>意图</span><span>接待</span><span>时长</span><span>状态</span>
            </div>
            <div v-for="c in live" :key="c.id" class="live-tr">
              <span class="mono">{{ c.phone }}</span>
              <span>{{ c.intent }}</span>
              <span><i class="type-dot" :class="c.type === 'AI' ? 'ai' : 'human'"></i>{{ c.type }}</span>
              <span class="mono">{{ c.duration }}</span>
              <span class="state" :class="{ warn: c.status !== '已完成' }">{{ c.status }}</span>
            </div>
          </div>
        </div>

        <div class="panel">
          <div class="panel-head">
            <h3>坐席接听排行</h3>
            <span class="panel-tag">今日</span>
          </div>
          <div class="rank-list">
            <div v-for="(s, i) in topSeats" :key="s.id" class="rank-row">
              <span class="rank-no" :class="{ top: i < 3 }">{{ i + 1 }}</span>
              <span class="rank-avatar">{{ s.name.slice(0, 1) }}</span>
              <div class="rank-info">
                <div class="rank-name">{{ s.name }}<span>{{ s.group }}</span></div>
                <div class="rank-bar"><i :style="{ width: ((s.calls || 0) / (topSeats[0]?.calls || 1)) * 100 + '%' }"></i></div>
              </div>
              <span class="rank-num">{{ s.calls }}<small>通</small></span>
            </div>
          </div>
        </div>

        <div class="panel">
          <div class="panel-head">
            <h3>线路与系统健康</h3>
            <span class="panel-tag">SIP</span>
          </div>
          <div class="line-list">
            <div v-for="l in lineStats" :key="l.id" class="line-row">
              <span class="line-dot" :class="{ bad: l.status !== '在线' }"></span>
              <span class="line-name">{{ l.name }}</span>
              <span class="line-num">{{ l.number }}</span>
              <div class="line-bar"><i :style="{ width: (l.used / l.channels) * 100 + '%' }"></i></div>
              <span class="line-used">{{ l.used }}/{{ l.channels }}</span>
            </div>
          </div>
          <div class="health-list">
            <div v-for="h in health" :key="h.name" class="health-row">
              <span class="health-dot" :class="h.tone"></span>
              <span class="health-name">{{ h.name }}</span>
              <span class="health-state" :class="h.tone">{{ h.value }}</span>
              <span class="health-latency">{{ h.latency }}</span>
            </div>
          </div>
        </div>
      </section>
    </main>
  </div>
</template>

<style scoped>
.screen {
  position: fixed;
  inset: 0;
  overflow-y: auto;
  background: #050a15;
  color: #dbe8ff;
  font-family: var(--font);
  padding: 16px 22px 22px;
}
.screen-grid {
  position: fixed;
  inset: 0;
  background-image: linear-gradient(rgba(78, 161, 255, 0.05) 1px, transparent 1px),
    linear-gradient(90deg, rgba(78, 161, 255, 0.05) 1px, transparent 1px);
  background-size: 56px 56px;
  mask-image: radial-gradient(ellipse at 50% 20%, #000 20%, transparent 85%);
  pointer-events: none;
}
.screen-glow {
  position: fixed;
  border-radius: 50%;
  filter: blur(80px);
  pointer-events: none;
  z-index: 0;
}
.g1 {
  width: 680px;
  height: 420px;
  left: 10%;
  top: -210px;
  background: rgba(30, 90, 220, 0.28);
}
.g2 {
  width: 560px;
  height: 400px;
  right: 0;
  bottom: -220px;
  background: rgba(14, 165, 233, 0.16);
}
.screen-header {
  position: relative;
  z-index: 1;
  display: flex;
  align-items: center;
  gap: 20px;
  padding: 4px 4px 14px;
  border-bottom: 1px solid rgba(78, 161, 255, 0.18);
}
.ghost-btn {
  display: inline-flex;
  align-items: center;
  gap: 6px;
  height: 30px;
  padding: 0 11px;
  border: 1px solid rgba(78, 161, 255, 0.24);
  border-radius: 7px;
  background: rgba(20, 40, 80, 0.4);
  color: #9dc0f0;
  font-size: 12px;
}
.ghost-btn:hover {
  border-color: rgba(78, 161, 255, 0.55);
  color: #fff;
}
.ghost-btn.icon {
  width: 30px;
  padding: 0;
  justify-content: center;
}
.screen-title {
  display: flex;
  align-items: center;
  gap: 10px;
  margin: 0 auto;
  position: absolute;
  left: 50%;
  transform: translateX(-50%);
}
.screen-title img {
  width: 34px;
  height: 34px;
}
.screen-title h1 {
  font-size: 18px;
  font-weight: 600;
  letter-spacing: 1.5px;
  background: linear-gradient(180deg, #fff, #9cc8ff);
  -webkit-background-clip: text;
  background-clip: text;
  color: transparent;
}
.screen-title p {
  font-size: 10.5px;
  color: rgba(150, 190, 245, 0.65);
  letter-spacing: 2px;
  margin-top: 1px;
}
.screen-right {
  margin-left: auto;
  display: flex;
  align-items: center;
  gap: 16px;
}
.live-pill {
  display: inline-flex;
  align-items: center;
  gap: 6px;
  height: 24px;
  padding: 0 10px;
  border-radius: 99px;
  border: 1px solid rgba(52, 211, 153, 0.35);
  background: rgba(52, 211, 153, 0.08);
  color: #6ee7b7;
  font-size: 10.5px;
}
.live-dot {
  width: 6px;
  height: 6px;
  border-radius: 50%;
  background: #34d399;
  animation: blink 1.6s infinite;
}
@keyframes blink {
  0%, 100% { opacity: 1; box-shadow: 0 0 0 0 rgba(52, 211, 153, 0.4); }
  50% { opacity: 0.5; box-shadow: 0 0 0 5px rgba(52, 211, 153, 0); }
}
.clock {
  display: flex;
  flex-direction: column;
  align-items: flex-end;
  line-height: 1.2;
}
.clock strong {
  font-family: monospace;
  font-size: 19px;
  color: #eaf3ff;
  letter-spacing: 1px;
}
.clock span {
  font-size: 10px;
  color: rgba(150, 190, 245, 0.55);
}
.screen-body {
  position: relative;
  z-index: 1;
  max-width: 1760px;
  margin: 0 auto;
  padding-top: 14px;
  display: flex;
  flex-direction: column;
  gap: 12px;
}
.kpi-row {
  display: grid;
  grid-template-columns: repeat(5, 1fr);
  gap: 12px;
}
.panel {
  background: linear-gradient(160deg, rgba(16, 34, 68, 0.82), rgba(8, 19, 42, 0.86));
  border: 1px solid rgba(78, 161, 255, 0.18);
  border-radius: 10px;
  padding: 14px 16px;
  position: relative;
  overflow: hidden;
}
.panel::before {
  content: "";
  position: absolute;
  left: 0;
  top: 0;
  width: 36px;
  height: 1px;
  background: #4ea1ff;
  box-shadow: 0 0 12px #4ea1ff;
}
.kpi-card {
  padding: 13px 16px;
}
.kpi-head {
  display: flex;
  align-items: center;
  gap: 8px;
}
.kpi-ico {
  width: 28px;
  height: 28px;
  border-radius: 7px;
  display: grid;
  place-items: center;
  background: rgba(78, 161, 255, 0.12);
  color: #7db9ff;
}
.kpi-ico.cyan { color: #67e8f9; background: rgba(34, 211, 238, 0.1); }
.kpi-ico.green { color: #6ee7b7; background: rgba(52, 211, 153, 0.1); }
.kpi-ico.purple { color: #c4b5fd; background: rgba(167, 139, 250, 0.1); }
.kpi-ico.orange { color: #fcd34d; background: rgba(251, 191, 36, 0.1); }
.kpi-name {
  font-size: 11.5px;
  color: rgba(170, 205, 250, 0.72);
}
.kpi-val {
  margin-top: 9px;
  font-size: 25px;
  font-weight: 600;
  letter-spacing: 0.4px;
  font-variant-numeric: tabular-nums;
  background: linear-gradient(180deg, #fff, #a9cdff);
  -webkit-background-clip: text;
  background-clip: text;
  color: transparent;
}
.kpi-foot {
  display: flex;
  align-items: flex-end;
  gap: 10px;
  margin-top: 6px;
}
.kpi-delta {
  font-size: 10px;
  color: #6ee7b7;
}
.kpi-spark {
  margin-left: auto;
  display: flex;
  align-items: flex-end;
  gap: 2px;
  height: 20px;
  width: 72px;
}
.kpi-spark i {
  flex: 1;
  background: linear-gradient(180deg, rgba(78, 161, 255, 0.9), rgba(78, 161, 255, 0.08));
  border-radius: 1px;
  min-height: 2px;
}
.main-row {
  display: grid;
  grid-template-columns: minmax(0, 2.1fr) minmax(340px, 1fr);
  gap: 12px;
}
.panel-head {
  display: flex;
  align-items: center;
  margin-bottom: 10px;
}
.panel-head h3 {
  font-size: 13px;
  font-weight: 500;
  color: #cfe4ff;
  letter-spacing: 0.6px;
  padding-left: 9px;
  position: relative;
}
.panel-head h3::before {
  content: "";
  position: absolute;
  left: 0;
  top: 2px;
  bottom: 2px;
  width: 2px;
  border-radius: 2px;
  background: #4ea1ff;
  box-shadow: 0 0 8px #4ea1ff;
}
.panel-tag {
  margin-left: auto;
  font-size: 9.5px;
  color: rgba(140, 185, 245, 0.65);
  border: 1px solid rgba(78, 161, 255, 0.2);
  border-radius: 4px;
  padding: 1px 6px;
  letter-spacing: 0.5px;
}
.panel-tag.live {
  color: #6ee7b7;
  border-color: rgba(52, 211, 153, 0.3);
}
.chart-panel {
  padding-bottom: 6px;
}
.donut-body {
  padding: 4px 2px 10px;
}
.ai-summary {
  display: flex;
  gap: 8px;
  border-top: 1px solid rgba(78, 161, 255, 0.12);
  padding-top: 10px;
}
.ai-summary div {
  flex: 1;
  display: flex;
  flex-direction: column;
  gap: 1px;
}
.ai-summary span {
  font-size: 9.5px;
  color: rgba(150, 190, 245, 0.55);
}
.ai-summary strong {
  font-size: 13px;
  color: #b9d7ff;
  font-weight: 500;
}
.bottom-row {
  display: grid;
  grid-template-columns: minmax(0, 1.55fr) minmax(280px, 1fr) minmax(300px, 1.1fr);
  gap: 12px;
}
.live-table {
  display: flex;
  flex-direction: column;
}
.live-tr {
  display: grid;
  grid-template-columns: 1.05fr 1fr 0.7fr 0.65fr 0.8fr;
  align-items: center;
  gap: 6px;
  padding: 7px 4px;
  border-bottom: 1px solid rgba(78, 161, 255, 0.08);
  font-size: 11px;
  color: rgba(190, 215, 250, 0.8);
}
.live-tr:last-child {
  border-bottom: 0;
}
.live-th {
  color: rgba(140, 180, 235, 0.5);
  font-size: 10px;
}
.type-dot {
  width: 5px;
  height: 5px;
  border-radius: 50%;
  display: inline-block;
  margin-right: 4px;
}
.type-dot.ai { background: #22d3ee; }
.type-dot.human { background: #fbbf24; }
.state {
  color: #6ee7b7;
}
.state.warn {
  color: #fbbf24;
}
.rank-list {
  display: flex;
  flex-direction: column;
  gap: 8px;
}
.rank-row {
  display: flex;
  align-items: center;
  gap: 8px;
}
.rank-no {
  width: 16px;
  height: 16px;
  border-radius: 4px;
  display: grid;
  place-items: center;
  font-size: 9.5px;
  color: rgba(150, 190, 245, 0.6);
  background: rgba(78, 161, 255, 0.08);
}
.rank-no.top {
  color: #041018;
  background: #7db9ff;
  font-weight: 600;
}
.rank-avatar {
  width: 24px;
  height: 24px;
  border-radius: 50%;
  background: rgba(78, 161, 255, 0.16);
  color: #9cc8ff;
  display: grid;
  place-items: center;
  font-size: 10px;
}
.rank-info {
  flex: 1;
  min-width: 0;
}
.rank-name {
  font-size: 11px;
  color: #cfe4ff;
  display: flex;
  align-items: center;
  gap: 6px;
}
.rank-name span {
  font-size: 9px;
  color: rgba(150, 190, 245, 0.45);
}
.rank-bar {
  height: 3px;
  border-radius: 99px;
  background: rgba(78, 161, 255, 0.12);
  margin-top: 4px;
  overflow: hidden;
}
.rank-bar i {
  display: block;
  height: 100%;
  background: linear-gradient(90deg, #4ea1ff, #22d3ee);
  border-radius: inherit;
}
.rank-num {
  font-size: 12px;
  color: #b9d7ff;
  font-variant-numeric: tabular-nums;
}
.rank-num small {
  font-size: 9px;
  color: rgba(150, 190, 245, 0.45);
  margin-left: 1px;
}
.line-list {
  display: flex;
  flex-direction: column;
  gap: 7px;
  padding-bottom: 9px;
  border-bottom: 1px solid rgba(78, 161, 255, 0.12);
}
.line-row {
  display: flex;
  align-items: center;
  gap: 7px;
  font-size: 10.5px;
}
.line-dot {
  width: 5px;
  height: 5px;
  border-radius: 50%;
  background: #34d399;
}
.line-dot.bad {
  background: #f87171;
}
.line-name {
  width: 46px;
  color: #b9d7ff;
}
.line-num {
  color: rgba(150, 190, 245, 0.5);
  font-family: monospace;
  font-size: 9.5px;
}
.line-bar {
  flex: 1;
  height: 3px;
  border-radius: 99px;
  background: rgba(78, 161, 255, 0.12);
  overflow: hidden;
}
.line-bar i {
  display: block;
  height: 100%;
  background: #4ea1ff;
}
.line-used {
  width: 38px;
  text-align: right;
  color: rgba(150, 190, 245, 0.6);
}
.health-list {
  padding-top: 8px;
  display: flex;
  flex-direction: column;
  gap: 6px;
}
.health-row {
  display: flex;
  align-items: center;
  gap: 7px;
  font-size: 10.5px;
}
.health-dot {
  width: 5px;
  height: 5px;
  border-radius: 50%;
  background: #34d399;
}
.health-dot.orange {
  background: #fbbf24;
}
.health-name {
  color: rgba(190, 215, 250, 0.75);
  flex: 1;
}
.health-state {
  color: #6ee7b7;
  font-size: 9.5px;
}
.health-state.orange {
  color: #fbbf24;
}
.health-latency {
  color: rgba(150, 190, 245, 0.5);
  font-family: monospace;
  font-size: 9.5px;
  width: 40px;
  text-align: right;
}
@media (max-width: 1280px) {
  .kpi-row { grid-template-columns: repeat(3, 1fr); }
  .main-row { grid-template-columns: 1fr; }
  .bottom-row { grid-template-columns: 1fr; }
  .screen-title { position: static; transform: none; margin: 0 auto; }
}
@media (max-width: 760px) {
  .screen { padding: 10px; }
  .kpi-row { grid-template-columns: 1fr 1fr; }
  .screen-title p, .clock span { display: none; }
}
</style>
