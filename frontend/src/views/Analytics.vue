<script setup>
import { computed, onMounted, onUnmounted, ref, watch } from 'vue'
import Icon from '@/components/Icon.vue'
import TrendChart from '@/components/TrendChart.vue'
import Donut from '@/components/Donut.vue'
import { api } from '@/api'
import { toast, formatNumber } from '@/store'

const period = ref('today')
const loading = ref(false)
const error = ref('')
const overview = ref({
  kpi: { total: 0, ai: 0, human: 0, avgDurationSec: 0 },
  trend: [],
  intentDist: [],
  seatStatus: [],
  seats: [],
  recent: [],
})
const periods = [
  { key: 'today', label: '今日' },
  { key: 'week', label: '近 7 天' },
  { key: 'month', label: '近 30 天' },
]

const kpi = computed(() => overview.value.kpi || {})
const trend = computed(() => overview.value.trend || [])
const intentDist = computed(() => overview.value.intentDist || [])
const seats = computed(() => overview.value.seats || [])
const recent = computed(() => overview.value.recent || [])
const seatStatus = computed(() => overview.value.seatStatus || [])
const labels = computed(() => trend.value.map((d) => d.label))
const series = computed(() => [
  { name: '呼入', color: '#2f6bff', values: trend.value.map((d) => Number(d.inbound || 0)) },
  { name: '呼出', color: '#16a34a', values: trend.value.map((d) => Number(d.outbound || 0)) },
  { name: 'AI 接待', color: '#7c3aed', values: trend.value.map((d) => Number(d.ai || 0)) },
])
const kpis = computed(() => [
  { label: '通话总量', value: Number(kpi.value.total || 0), suffix: '通', delta: '', up: true, note: '当前周期', icon: 'phone-call', tone: 'blue', bars: [] },
  { label: 'AI 接待', value: Number(kpi.value.ai || 0), suffix: '通', delta: '', up: true, note: '当前周期', icon: 'bot', tone: 'green', bars: [] },
  { label: '人工坐席', value: Number(kpi.value.human || 0), suffix: '通', delta: '', up: true, note: '当前周期', icon: 'headphones', tone: 'purple', bars: [] },
  { label: '平均通话时长', value: formatDuration(kpi.value.avgDurationSec), suffix: '', delta: '', up: false, note: '当前周期', icon: 'clock', tone: 'orange', bars: [] },
])
const statusSummary = computed(() => seatStatus.value.map((s) => ({ ...s, count: Number(s.value || 0) })))
const seatTotal = computed(() => statusSummary.value.reduce((sum, item) => sum + item.count, 0))
const liveCalls = computed(() => recent.value.filter((r) => r.status === '通话中').slice(0, 4))

function formatDuration(seconds) {
  const value = Math.max(0, Number(seconds) || 0)
  return `${String(Math.floor(value / 60)).padStart(2, '0')}:${String(Math.floor(value % 60)).padStart(2, '0')}`
}

async function load() {
  loading.value = true
  error.value = ''
  try {
    overview.value = await api.overview(period.value)
  } catch (e) {
    error.value = e?.message || '分析数据加载失败'
    toast(error.value, 'error')
  } finally {
    loading.value = false
  }
}

let refreshTimer = null
onMounted(() => {
  load()
  refreshTimer = window.setInterval(load, 30000)
})
onUnmounted(() => window.clearInterval(refreshTimer))
watch(period, load)

function exportReport() {
  const rows = [
    ['指标', '数值'],
    ['通话总量', kpi.value.total || 0],
    ['AI 接待', kpi.value.ai || 0],
    ['人工坐席', kpi.value.human || 0],
    ['平均通话时长（秒）', kpi.value.avgDurationSec || 0],
    [],
    ['时间', '呼入', '呼出', 'AI 接待'],
    ...trend.value.map((d) => [d.label, d.inbound || 0, d.outbound || 0, d.ai || 0]),
    [],
    ['号码', '方向', '类型', '状态', '时长', '开始时间', '线路', '坐席'],
    ...recent.value.map((r) => [r.phone, r.direction, r.type, r.status, r.duration, r.startTime, r.line, r.seat]),
  ]
  const csv = rows.map((row) => row.map((v) => `"${String(v ?? '').replace(/"/g, '""')}"`).join(',')).join('\n')
  const blob = new Blob(['\uFEFF' + csv], { type: 'text/csv;charset=utf-8' })
  const url = URL.createObjectURL(blob)
  const link = document.createElement('a')
  link.href = url
  link.download = `SmartCall-分析报表-${period.value}-${new Date().toISOString().slice(0, 10)}.csv`
  link.click()
  URL.revokeObjectURL(url)
  toast('报表已导出')
}

function badgeTone(value) {
  if (/已完成|已解决|正常/.test(value)) return 'success'
  if (/未接通|排队放弃|异常/.test(value)) return 'danger'
  if (/已转接|待跟进/.test(value)) return 'warning'
  return 'primary'
}
</script>

<template>
  <div class="page analytics">
    <div class="page-head">
      <div>
        <h1>分析页</h1>
        <p>SmartCall 全链路运营概览 · 数据每 30 秒自动刷新</p>
      </div>
      <div class="page-actions">
        <div class="segmented">
          <button v-for="p in periods" :key="p.key" :class="{ active: period === p.key }" @click="period = p.key">{{ p.label }}</button>
        </div>
        <button class="btn" @click="exportReport"><Icon name="download" :size="14" />导出报表</button>
      </div>
    </div>

    <div v-if="error" class="card" style="padding: 12px 16px; margin-bottom: 14px; color: var(--danger)">{{ error }}</div>
    <div class="kpi-grid">
      <div v-for="k in kpis" :key="k.label" class="card kpi">
        <div class="kpi-top">
          <span class="kpi-icon" :class="k.tone"><Icon :name="k.icon" :size="19" /></span>
          <span class="kpi-label">{{ k.label }}</span>
          <span v-if="k.delta" class="badge" :class="k.up ? 'badge-success' : 'badge-danger'">
            <Icon :name="k.up ? 'arrow-up' : 'arrow-down'" :size="10" />{{ k.delta }}
          </span>
        </div>
        <div class="kpi-value">
          {{ typeof k.value === 'number' ? formatNumber(k.value) : k.value }}<span class="kpi-suffix">{{ k.suffix }}</span>
        </div>
        <div class="kpi-bottom">
          <span class="kpi-note">{{ k.note }}</span>
          <div class="micro-bars">
            <span v-for="(b, i) in k.bars" :key="i" :style="{ height: b + '%' }" :class="k.tone"></span>
          </div>
        </div>
      </div>
    </div>

    <div class="chart-grid">
      <section class="card">
        <div class="card-head">
          <div>
            <div class="card-title">通话趋势</div>
            <div class="card-subtitle">呼入、呼出与 AI 接待量变化</div>
          </div>
          <div class="card-actions">
            <span class="badge badge-primary"><span class="dot"></span>实时数据</span>
          </div>
        </div>
        <div class="card-body">
          <TrendChart v-if="trend.length" :labels="labels" :series="series" :height="250" />
          <div v-else class="empty">暂无通话趋势数据</div>
        </div>
      </section>

      <section class="card">
        <div class="card-head">
          <div>
            <div class="card-title">意图分布</div>
            <div class="card-subtitle">AI 识别的来电意图占比</div>
          </div>
        </div>
        <div class="card-body">
          <Donut v-if="intentDist.length" :data="intentDist" :size="148" center-label="意图总量" :center-value="String(kpi.ai || 0)" />
          <div v-else class="empty">暂无意图数据</div>
          <div class="divider"></div>
          <div class="intent-note">
            <Icon name="sparkles" :size="15" />
            <span>意图统计接口接入后显示识别占比。</span>
          </div>
        </div>
      </section>
    </div>

    <div class="bottom-grid">
      <section class="card">
        <div class="card-head">
          <div>
            <div class="card-title">坐席状态</div>
            <div class="card-subtitle">当前在线坐席实时分布</div>
          </div>
          <div class="card-actions"><span class="text-xs muted">共 {{ seatTotal }} 人</span></div>
        </div>
        <div class="card-body seat-body">
          <div v-for="s in statusSummary" :key="s.label" class="seat-row">
            <span class="dot" :style="{ background: s.color, boxShadow: '0 0 0 3px ' + s.color + '22' }"></span>
            <span class="seat-label">{{ s.label }}</span>
            <div class="progress"><span :style="{ width: seatTotal ? (s.count / seatTotal) * 100 + '%' : '0%', background: s.color }"></span></div>
            <span class="seat-count">{{ s.count }} 人</span>
          </div>
          <div class="live-list">
            <div class="live-title">正在通话</div>
            <div v-for="c in liveCalls.slice(0, 3)" :key="c.id" class="live-item">
              <span class="pulse-dot"></span>
              <span class="live-phone">{{ c.phone }}</span>
              <span class="live-seat">{{ (c.seat || '').split(' · ')[0] }}</span>
              <span class="live-time">{{ c.duration }}</span>
            </div>
            <div v-if="!liveCalls.length" class="empty" style="padding: 12px 0">暂无正在通话</div>
          </div>
        </div>
      </section>

      <section class="card">
        <div class="card-head">
          <div>
            <div class="card-title">最近通话</div>
            <div class="card-subtitle">最新 6 条通话记录</div>
          </div>
          <div class="card-actions">
            <router-link to="/call/records" class="btn btn-sm">查看全部<Icon name="arrow-right" :size="12" /></router-link>
          </div>
        </div>
        <div class="table-wrap">
          <table class="table">
            <thead>
              <tr>
                <th>号码</th>
                <th>方向</th>
                <th>意图</th>
                <th>接待</th>
                <th>时长</th>
                <th>状态</th>
              </tr>
            </thead>
            <tbody>
              <tr v-for="r in recent" :key="r.id">
                <td><span class="mono strong">{{ r.phone }}</span></td>
                <td>
                  <span class="inline text-xs">
                    <Icon :name="r.direction === '呼入' ? 'phone-incoming' : 'phone-outgoing'" :size="13" :style="{ color: r.direction === '呼入' ? 'var(--success)' : 'var(--primary)' }" />
                    {{ r.direction }}
                  </span>
                </td>
                <td>{{ r.intent }}</td>
                <td><span class="badge" :class="r.type === 'AI' ? 'badge-primary' : 'badge-purple'">{{ r.type }}</span></td>
                <td class="mono">{{ r.duration }}</td>
                <td><span class="badge" :class="'badge-' + badgeTone(r.status)">{{ r.status }}</span></td>
              </tr>
              <tr v-if="!recent.length">
                <td colspan="6"><div class="empty"><Icon name="inbox" :size="24" />暂无通话记录</div></td>
              </tr>
            </tbody>
          </table>
        </div>
      </section>
    </div>
  </div>
</template>

<style scoped>
.kpi-grid {
  display: grid;
  grid-template-columns: repeat(4, 1fr);
  gap: 14px;
}
.kpi {
  padding: 16px 18px;
  position: relative;
  overflow: hidden;
}
.kpi-top {
  display: flex;
  align-items: center;
  gap: 8px;
}
.kpi-icon {
  width: 32px;
  height: 32px;
  border-radius: 9px;
  display: grid;
  place-items: center;
}
.kpi-icon.blue { background: var(--primary-soft); color: var(--primary); }
.kpi-icon.green { background: var(--success-soft); color: var(--success); }
.kpi-icon.purple { background: var(--purple-soft); color: var(--purple); }
.kpi-icon.orange { background: var(--warning-soft); color: var(--warning); }
.kpi-label {
  font-size: 13px;
  color: var(--text-2);
  font-weight: 500;
}
.kpi-top .badge {
  margin-left: auto;
}
.kpi-value {
  margin-top: 12px;
  font-size: 27px;
  font-weight: 650;
  letter-spacing: -0.3px;
  line-height: 1.1;
  font-variant-numeric: tabular-nums;
}
.kpi-suffix {
  font-size: 12px;
  font-weight: 400;
  color: var(--muted);
  margin-left: 4px;
}
.kpi-bottom {
  display: flex;
  align-items: flex-end;
  gap: 10px;
  margin-top: 10px;
}
.kpi-note {
  font-size: 11px;
  color: var(--subtle);
}
.micro-bars {
  margin-left: auto;
  display: flex;
  align-items: flex-end;
  gap: 2px;
  height: 26px;
  width: 90px;
}
.micro-bars span {
  flex: 1;
  border-radius: 2px 2px 0 0;
  opacity: 0.75;
  min-height: 3px;
}
.micro-bars .blue { background: var(--primary); }
.micro-bars .green { background: var(--success); }
.micro-bars .purple { background: var(--purple); }
.micro-bars .orange { background: var(--warning); }
.chart-grid {
  display: grid;
  grid-template-columns: minmax(0, 1.85fr) minmax(320px, 1fr);
  gap: 14px;
  margin-top: 14px;
}
.bottom-grid {
  display: grid;
  grid-template-columns: minmax(320px, 0.9fr) minmax(0, 1.6fr);
  gap: 14px;
  margin-top: 14px;
}
.intent-note {
  display: flex;
  gap: 8px;
  align-items: flex-start;
  color: var(--muted);
  font-size: 12px;
  line-height: 1.6;
  background: var(--primary-soft-2);
  border-radius: 8px;
  padding: 10px 12px;
}
.intent-note svg {
  color: var(--primary);
  margin-top: 1px;
}
.intent-note strong {
  color: var(--text);
}
.seat-body {
  display: flex;
  flex-direction: column;
  gap: 13px;
}
.seat-row {
  display: flex;
  align-items: center;
  gap: 9px;
}
.seat-label {
  width: 48px;
  font-size: 12px;
  color: var(--text-2);
}
.seat-row .progress {
  flex: 1;
  height: 5px;
}
.seat-count {
  width: 38px;
  text-align: right;
  font-size: 11.5px;
  color: var(--muted);
  font-variant-numeric: tabular-nums;
}
.live-list {
  margin-top: 6px;
  border-top: 1px dashed var(--border);
  padding-top: 12px;
}
.live-title {
  font-size: 11.5px;
  color: var(--subtle);
  margin-bottom: 8px;
}
.live-item {
  display: flex;
  align-items: center;
  gap: 8px;
  padding: 6px 0;
  font-size: 12px;
}
.pulse-dot {
  width: 6px;
  height: 6px;
  border-radius: 50%;
  background: var(--success);
  animation: livePulse 1.6s infinite;
}
@keyframes livePulse {
  0% { box-shadow: 0 0 0 0 rgba(22, 163, 74, 0.45); }
  70% { box-shadow: 0 0 0 6px rgba(22, 163, 74, 0); }
  100% { box-shadow: 0 0 0 0 rgba(22, 163, 74, 0); }
}
.live-phone {
  font-family: monospace;
  color: var(--text-2);
}
.live-seat {
  margin-left: auto;
  color: var(--muted);
}
.live-time {
  font-family: monospace;
  color: var(--text);
  width: 44px;
  text-align: right;
}
@media (max-width: 1200px) {
  .kpi-grid { grid-template-columns: repeat(2, 1fr); }
  .chart-grid { grid-template-columns: 1fr; }
  .bottom-grid { grid-template-columns: 1fr; }
}
@media (max-width: 620px) {
  .kpi-grid { grid-template-columns: 1fr; }
}
</style>
