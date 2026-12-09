<script setup>
import { computed, nextTick, onMounted, onUnmounted, ref, watch } from 'vue'
import { useRouter } from 'vue-router'
import Icon from '@/components/Icon.vue'
import { api } from '@/api'
import { toast, formatNumber } from '@/store'

const keyword = ref('')
const direction = ref('')
const callType = ref('')
const statusFilter = ref('')
const page = ref(1)
const pageSize = 8
const router = useRouter()
const detail = ref(null)
const playing = ref(false)
const audioEl = ref(null)
const recordingUrl = ref('')
const currentSec = ref(0)
const totalSec = ref(0)
const audioLoading = ref(false)
const ticketOpen = ref(false)
const ticketSaving = ref(false)
const createdTicket = ref(null)
const ticketForm = ref({ title: '', type: '咨询', priority: '普通', description: '', assignee: '未分配' })
const rows = ref([])
const total = ref(0)
const loading = ref(false)
const kpi = ref({ total: 0, ai: 0, human: 0, avgDurationSec: 0 })
let searchTimer = null

const totalPages = computed(() => Math.max(1, Math.ceil(total.value / pageSize)))
const stats = computed(() => {
  const k = kpi.value || {}
  const all = Number(k.total || 0)
  const ai = Number(k.ai || 0)
  const human = Number(k.human || 0)
  return [
    { label: '今日通话', value: formatNumber(all), note: '来自数据库', icon: 'phone-call', tone: 'blue' },
    { label: 'AI 接待', value: formatNumber(ai), note: all ? `占比 ${Math.round((ai / all) * 100)}%` : '暂无数据', icon: 'bot', tone: 'green' },
    { label: '人工接听', value: formatNumber(human), note: '来自数据库', icon: 'headphones', tone: 'purple' },
    { label: '平均通话时长', value: formatDuration(k.avgDurationSec), note: '今日', icon: 'clock', tone: 'orange' },
  ]
})
const activeTranscript = computed(() => detail.value?.transcript || [])
const progress = computed(() => (totalSec.value ? Math.min(100, (currentSec.value / totalSec.value) * 100) : 0))
const canPlay = computed(() => Boolean(detail.value?.recording))

function formatDuration(seconds) {
  const value = Math.max(0, Number(seconds) || 0)
  return `${String(Math.floor(value / 60)).padStart(2, '0')}:${String(Math.floor(value % 60)).padStart(2, '0')}`
}

function parseDuration(text) {
  const parts = String(text || '').split(':').map((item) => Number(item))
  if (parts.length === 2) return Math.max(0, (parts[0] || 0) * 60 + (parts[1] || 0))
  return Math.max(0, Number(text) || 0)
}

async function loadStats() {
  try {
    const data = await api.overview('today')
    kpi.value = data.kpi || kpi.value
  } catch {
    // 统计失败不影响列表
  }
}

async function refresh() {
  await Promise.all([load(), loadStats()])
  toast(`已刷新，共 ${total.value} 条通话记录`)
}

async function load() {
  loading.value = true
  try {
    const data = await api.records({
      pageNum: page.value,
      pageSize,
      keyword: keyword.value.trim(),
      direction: direction.value,
      type: callType.value,
      status: statusFilter.value,
    })
    rows.value = data.list || []
    total.value = Number(data.total || 0)
  } catch (e) {
    rows.value = []
    total.value = 0
    toast(e?.message || '通话记录加载失败', 'error')
  } finally {
    loading.value = false
  }
}

function go(target) {
  page.value = Math.max(1, Math.min(totalPages.value, target))
}

watch([direction, callType, statusFilter], () => {
  if (page.value === 1) load()
  else page.value = 1
})
watch(page, load)
watch(keyword, () => {
  clearTimeout(searchTimer)
  searchTimer = setTimeout(() => {
    if (page.value === 1) load()
    else page.value = 1
  }, 300)
})

onMounted(() => {
  load()
  loadStats()
})

function tone(value) {
  if (/已完成|已解决/.test(value)) return 'success'
  if (/未接通|放弃|异常/.test(value)) return 'danger'
  if (/转接|排队/.test(value)) return 'warning'
  return 'primary'
}

function releaseRecording() {
  if (recordingUrl.value) URL.revokeObjectURL(recordingUrl.value)
  recordingUrl.value = ''
  currentSec.value = 0
}

async function loadRecording(fileId) {
  releaseRecording()
  if (!fileId) return false
  audioLoading.value = true
  try {
    const blob = await api.recordingBlob(fileId)
    recordingUrl.value = URL.createObjectURL(blob)
    return true
  } catch (e) {
    toast(e?.message || '录音加载失败', 'error')
    return false
  } finally {
    audioLoading.value = false
  }
}

async function openDetail(row, autoplay = false) {
  stopAudio()
  releaseRecording()
  createdTicket.value = null
  ticketOpen.value = false
  totalSec.value = parseDuration(row.duration)
  detail.value = null
  try {
    detail.value = await api.recordDetail(row.id)
    totalSec.value = parseDuration(detail.value.duration)
    if (detail.value.recording) {
      const loaded = await loadRecording(detail.value.recording)
      if (loaded && autoplay) {
        await nextTick()
        await play()
      }
    } else if (autoplay) {
      toast('该通话暂无录音文件', 'error')
    }
  } catch (e) {
    toast(e?.message || '通话详情加载失败', 'error')
  }
}

async function play() {
  if (!detail.value) return
  if (!recordingUrl.value) {
    if (!detail.value.recording) {
      toast('该通话暂无录音文件', 'error')
      return
    }
    const loaded = await loadRecording(detail.value.recording)
    if (!loaded) return
    await nextTick()
  }
  try {
    await audioEl.value?.play()
  } catch {
    toast('浏览器阻止了自动播放，请点击播放按钮', 'error')
  }
}

function togglePlay() {
  if (!detail.value) return
  if (playing.value) audioEl.value?.pause()
  else play()
}

function stopAudio() {
  if (audioEl.value) {
    audioEl.value.pause()
    audioEl.value.currentTime = 0
  }
  playing.value = false
  currentSec.value = 0
}

function onLoadedMetadata() {
  const value = Number(audioEl.value?.duration)
  if (Number.isFinite(value) && value > 0) totalSec.value = value
}

function onTimeUpdate() {
  currentSec.value = Number(audioEl.value?.currentTime) || 0
}

function onEnded() {
  playing.value = false
  currentSec.value = totalSec.value
}

function onAudioError() {
  playing.value = false
  if (recordingUrl.value) toast('录音播放失败，文件可能已过期', 'error')
}

function seekFromEvent(event) {
  const audio = audioEl.value
  if (!audio || !totalSec.value) return
  const rect = event.currentTarget.getBoundingClientRect()
  const ratio = Math.min(1, Math.max(0, (event.clientX - rect.left) / rect.width))
  audio.currentTime = ratio * totalSec.value
  currentSec.value = audio.currentTime
}

function skip(seconds) {
  const audio = audioEl.value
  if (!audio) return
  audio.currentTime = Math.min(totalSec.value, Math.max(0, audio.currentTime + seconds))
  currentSec.value = audio.currentTime
}

async function downloadRecording() {
  if (!detail.value?.recording) {
    toast('该通话暂无录音文件', 'error')
    return
  }
  if (!recordingUrl.value) {
    const loaded = await loadRecording(detail.value.recording)
    if (!loaded) return
    await nextTick()
  }
  const a = document.createElement('a')
  a.href = recordingUrl.value
  a.download = `${detail.value.phone || '通话'}-${detail.value.startTime || '录音'}.wav`.replace(/[\\/:*?"<>|]/g, '-')
  a.click()
  toast('录音下载已开始')
}

function openTicket() {
  if (!detail.value) return
  const userTexts = (detail.value.transcript || []).filter((item) => item.role === 'user')
  ticketForm.value = {
    title: `${detail.value.phone} 来电工单`,
    type: '咨询',
    priority: '普通',
    description: userTexts.length ? `客户诉求：${userTexts[userTexts.length - 1].text}` : '',
    assignee: '未分配',
  }
  ticketOpen.value = true
}

async function createTicket() {
  if (!detail.value || !ticketForm.value.title.trim()) {
    toast('请填写工单标题', 'error')
    return
  }
  ticketSaving.value = true
  try {
    createdTicket.value = await api.ticketCreate({
      callId: detail.value.id,
      phone: detail.value.phone,
      ...ticketForm.value,
    })
    ticketOpen.value = false
    toast(`工单已创建：${createdTicket.value.ticketNo}`)
  } catch (e) {
    toast(e?.message || '工单创建失败', 'error')
  } finally {
    ticketSaving.value = false
  }
}

function viewTicket() {
  if (!createdTicket.value) return
  const ticketNo = createdTicket.value.ticketNo
  closeDrawer()
  router.push({ path: '/call/tickets', query: { keyword: ticketNo } })
}

function closeDrawer() {
  stopAudio()
  releaseRecording()
  detail.value = null
  ticketOpen.value = false
  createdTicket.value = null
}

function exportCsv() {
  const header = '通话ID,号码,方向,类型,意图,状态,时长,开始时间,线路,坐席'
  const body = rows.value
    .map((r) => [r.id, r.phone, r.direction, r.type, r.intent, r.status, r.duration, r.startTime, r.line, r.seat].join(','))
    .join('\n')
  const blob = new Blob([`\ufeff${header}\n${body}`], { type: 'text/csv;charset=utf-8' })
  const a = document.createElement('a')
  a.href = URL.createObjectURL(blob)
  a.download = `通话记录-${new Date().toISOString().slice(0, 10)}.csv`
  a.click()
  URL.revokeObjectURL(a.href)
  toast(`已导出 ${rows.value.length} 条通话记录`)
}

function fmtTime(t) {
  return t ? t.slice(5, 16) : ''
}

onUnmounted(() => {
  stopAudio()
  releaseRecording()
  clearTimeout(searchTimer)
})
</script>

<template>
  <div class="page">
    <div class="page-head">
      <div class="page-title-icon"><Icon name="history" :size="20" /></div>
      <div>
        <h1>通话记录</h1>
        <p>全量通话明细、录音与 AI 转写，支持按号码、方向与状态检索。</p>
      </div>
      <div class="page-actions">
        <button class="btn" @click="exportCsv"><Icon name="download" :size="14" />导出记录</button>
        <button class="btn btn-primary" :disabled="loading" @click="refresh"><Icon name="refresh" :size="14" />刷新</button>
      </div>
    </div>

    <div class="stat-row">
      <div v-for="s in stats" :key="s.label" class="card stat-card">
        <span class="stat-ico" :class="s.tone"><Icon :name="s.icon" :size="18" /></span>
        <div>
          <div class="stat-value">{{ s.value }}</div>
          <div class="stat-label">{{ s.label }}</div>
          <div class="stat-note">{{ s.note }}</div>
        </div>
      </div>
    </div>

    <section class="card">
      <div class="toolbar">
        <div class="filters">
          <div class="search-input">
            <Icon name="search" :size="15" />
            <input v-model="keyword" class="input" placeholder="搜索号码 / 通话ID / 坐席" @input="page = 1" />
          </div>
          <select v-model="direction" class="select" @change="page = 1">
            <option value="">全部方向</option>
            <option>呼入</option>
            <option>呼出</option>
          </select>
          <select v-model="callType" class="select" @change="page = 1">
            <option value="">全部接待</option>
            <option>AI</option>
            <option>人工</option>
          </select>
          <select v-model="statusFilter" class="select" @change="page = 1">
            <option value="">全部状态</option>
            <option>已完成</option>
            <option>已转接</option>
            <option>未接通</option>
            <option>排队放弃</option>
          </select>
        </div>
        <div class="toolbar-right"><span class="muted text-xs">共 {{ total }} 条</span></div>
      </div>

      <div class="table-wrap">
        <table class="table">
          <thead>
            <tr>
              <th>号码 / 通话ID</th>
              <th>方向</th>
              <th>接待</th>
              <th>意图</th>
              <th>坐席 / 线路</th>
              <th>时长</th>
              <th>开始时间</th>
              <th>状态</th>
              <th style="text-align: right">操作</th>
            </tr>
          </thead>
          <tbody>
            <tr v-for="r in rows" :key="r.id">
              <td>
                <div class="mono strong">{{ r.phone }}</div>
                <div class="cell-sub mono">{{ r.id }}</div>
              </td>
              <td>
                <span class="badge" :class="r.direction === '呼入' ? 'badge-success' : 'badge-primary'">
                  <Icon :name="r.direction === '呼入' ? 'phone-incoming' : 'phone-outgoing'" :size="11" />{{ r.direction }}
                </span>
              </td>
              <td><span class="badge" :class="r.type === 'AI' ? 'badge-primary' : 'badge-purple'">{{ r.type }}</span></td>
              <td>{{ r.intent }}</td>
              <td>
                <div class="text-sm">{{ r.seat }}</div>
                <div class="cell-sub">{{ r.line }}</div>
              </td>
              <td class="mono">{{ r.duration }}</td>
              <td class="text-xs muted">{{ fmtTime(r.startTime) }}</td>
              <td><span class="badge" :class="'badge-' + tone(r.status)">{{ r.status }}</span></td>
              <td>
                <div class="table-actions">
                  <button class="icon-btn" title="播放录音" @click.stop="openDetail(r, true)"><Icon name="play" :size="14" /></button>
                  <button class="btn btn-sm btn-ghost" @click="openDetail(r)">详情</button>
                </div>
              </td>
            </tr>
            <tr v-if="!rows.length">
              <td colspan="9"><div class="empty"><Icon name="inbox" :size="26" />{{ loading ? '正在加载…' : '没有匹配的通话记录' }}</div></td>
            </tr>
          </tbody>
        </table>
      </div>

      <div class="pagination">
        <span>第 {{ page }} / {{ totalPages }} 页</span>
        <div class="pages">
          <button class="page-btn" :disabled="page === 1" @click="go(page - 1)"><Icon name="chevron-left" :size="13" /></button>
          <button v-for="p in totalPages" :key="p" class="page-btn" :class="{ active: p === page }" @click="go(p)">{{ p }}</button>
          <button class="page-btn" :disabled="page === totalPages" @click="go(page + 1)"><Icon name="chevron-right" :size="13" /></button>
        </div>
      </div>
    </section>

    <div v-if="detail" class="drawer-mask" @click.self="closeDrawer">
      <div class="drawer">
        <div class="drawer-head">
          <div>
            <h3 style="font-size: 16px">{{ detail.phone }}</h3>
            <div class="text-xs muted" style="margin-top: 2px">{{ detail.id }} · {{ detail.startTime }}</div>
          </div>
          <span class="badge" :class="'badge-' + tone(detail.status)" style="margin-left: 12px">{{ detail.status }}</span>
          <button class="icon-btn" style="margin-left: auto" @click="closeDrawer"><Icon name="x" :size="18" /></button>
        </div>
        <div class="drawer-body">
          <div class="rec-player" :class="{ disabled: !canPlay }">
            <button class="play-btn" :disabled="audioLoading" @click="togglePlay">
              <Icon :name="playing ? 'pause' : 'play'" :size="17" />
            </button>
            <div class="wave" :class="{ playing }">
              <span v-for="(h, i) in [30, 55, 40, 72, 48, 88, 62, 44, 76, 58, 92, 66, 38, 70, 52, 84, 46, 64, 34, 56, 78, 42, 60, 48]" :key="i" :style="{ height: h + '%' }"></span>
            </div>
            <span class="rec-time">{{ formatDuration(currentSec) }} / {{ formatDuration(totalSec) }}</span>
          </div>
          <div class="rec-progress" :class="{ disabled: !canPlay }" @click="seekFromEvent">
            <span :style="{ width: progress + '%' }"></span>
            <i class="rec-thumb" :style="{ left: progress + '%' }"></i>
          </div>
          <div class="rec-controls">
            <button class="rec-skip" :disabled="!canPlay" @click="skip(-10)">-10s</button>
            <button class="rec-skip" :disabled="!canPlay" @click="skip(10)">+10s</button>
            <span v-if="audioLoading" class="muted text-xs">录音加载中…</span>
            <span v-else-if="!detail.recording" class="muted text-xs">暂无录音文件</span>
            <span v-else class="muted text-xs">可拖动进度条回听</span>
          </div>
          <audio
            v-if="recordingUrl"
            ref="audioEl"
            class="rec-audio"
            :src="recordingUrl"
            preload="metadata"
            @loadedmetadata="onLoadedMetadata"
            @timeupdate="onTimeUpdate"
            @play="playing = true"
            @pause="playing = false"
            @ended="onEnded"
            @error="onAudioError"
          ></audio>

          <div class="detail-grid">
            <div><span>方向</span><strong>{{ detail.direction }}</strong></div>
            <div><span>接待方式</span><strong>{{ detail.type }}</strong></div>
            <div><span>意图</span><strong>{{ detail.intent }}</strong></div>
            <div><span>情绪</span><strong :class="'sentiment-' + detail.sentiment">{{ detail.sentiment === 'positive' ? '积极' : detail.sentiment === 'negative' ? '消极' : '中性' }}</strong></div>
            <div><span>坐席</span><strong>{{ detail.seat }}</strong></div>
            <div><span>线路</span><strong>{{ detail.line }}</strong></div>
          </div>

          <div class="section-label">AI 通话摘要</div>
          <div class="summary-box">
            <Icon name="sparkles" :size="15" />
            <p>{{ detail.summary }}</p>
          </div>

          <div class="section-label">对话转写</div>
          <div class="transcript">
            <div v-for="(t, i) in activeTranscript" :key="i" class="bubble-row" :class="t.role">
              <span class="bubble-avatar">{{ t.role === 'ai' ? 'AI' : t.role === 'transferTalk' ? '人' : t.role === 'transfer' ? '转' : '客' }}</span>
              <div class="bubble">
                <div class="bubble-text">{{ t.text }}</div>
                <div class="bubble-time">{{ t.time }}</div>
              </div>
            </div>
          </div>
          <div v-if="createdTicket" class="ticket-created">
            <span><Icon name="check-circle" :size="15" />工单 {{ createdTicket.ticketNo }} 已创建</span>
            <button class="btn btn-sm" @click="viewTicket">查看工单</button>
          </div>
        </div>
        <div class="drawer-foot">
          <button class="btn" @click="downloadRecording"><Icon name="download" :size="14" />下载录音</button>
          <button class="btn" @click="openTicket"><Icon name="file-text" :size="14" />创建工单</button>
          <button class="btn btn-primary" @click="closeDrawer">关闭</button>
        </div>
      </div>
    </div>

    <div v-if="ticketOpen" class="modal-mask" @click.self="ticketOpen = false">
      <div class="modal">
        <div class="modal-head">
          <div>
            <h3>创建工单</h3>
            <div class="text-xs muted" style="margin-top: 2px">关联通话 {{ detail?.id }} · {{ detail?.phone }}</div>
          </div>
          <button class="icon-btn" style="margin-left: auto" @click="ticketOpen = false"><Icon name="x" :size="18" /></button>
        </div>
        <div class="modal-body">
          <div class="form-grid">
            <div class="field span-2">
              <label>工单标题<span class="req">*</span></label>
              <input v-model="ticketForm.title" class="input" placeholder="简要描述客户问题" />
            </div>
            <div class="field">
              <label>工单类型</label>
              <select v-model="ticketForm.type" class="select"><option>咨询</option><option>投诉</option><option>建议</option><option>故障</option><option>其他</option></select>
            </div>
            <div class="field">
              <label>优先级</label>
              <select v-model="ticketForm.priority" class="select"><option>普通</option><option>紧急</option><option>低</option></select>
            </div>
            <div class="field span-2">
              <label>处理人</label>
              <input v-model="ticketForm.assignee" class="input" placeholder="未分配" />
            </div>
            <div class="field span-2">
              <label>问题描述</label>
              <textarea v-model="ticketForm.description" class="textarea" placeholder="补充客户诉求、已尝试的处理方式等"></textarea>
            </div>
          </div>
        </div>
        <div class="modal-foot">
          <button class="btn" @click="ticketOpen = false">取消</button>
          <button class="btn btn-primary" :disabled="ticketSaving" @click="createTicket">{{ ticketSaving ? '创建中…' : '确认创建' }}</button>
        </div>
      </div>
    </div>
  </div>
</template>

<style scoped>
.page-title-icon {
  width: 40px;
  height: 40px;
  border-radius: 10px;
  background: var(--primary-soft);
  color: var(--primary);
  display: grid;
  place-items: center;
  flex-shrink: 0;
}
.stat-row {
  display: grid;
  grid-template-columns: repeat(4, 1fr);
  gap: 14px;
  margin-bottom: 14px;
}
.stat-card {
  display: flex;
  gap: 12px;
  padding: 15px 18px;
}
.stat-ico {
  width: 36px;
  height: 36px;
  border-radius: 9px;
  display: grid;
  place-items: center;
  flex-shrink: 0;
}
.stat-ico.blue { background: var(--primary-soft); color: var(--primary); }
.stat-ico.green { background: var(--success-soft); color: var(--success); }
.stat-ico.purple { background: var(--purple-soft); color: var(--purple); }
.stat-ico.orange { background: var(--warning-soft); color: var(--warning); }
.stat-value {
  font-size: 21px;
  font-weight: 650;
  line-height: 1.2;
  font-variant-numeric: tabular-nums;
}
.stat-label {
  font-size: 12px;
  color: var(--text-2);
  margin-top: 1px;
}
.stat-note {
  font-size: 10.5px;
  color: var(--subtle);
  margin-top: 2px;
}
.rec-player {
  display: flex;
  align-items: center;
  gap: 12px;
  background: var(--primary-soft-2);
  border: 1px solid var(--primary-soft);
  border-radius: 10px;
  padding: 12px 14px;
}
.play-btn {
  width: 38px;
  height: 38px;
  border-radius: 50%;
  border: 0;
  background: var(--primary);
  color: #fff;
  display: grid;
  place-items: center;
  flex-shrink: 0;
  box-shadow: 0 4px 12px -4px rgba(47, 107, 255, 0.6);
}
.wave {
  flex: 1;
  height: 36px;
  display: flex;
  align-items: center;
  gap: 3px;
}
.wave span {
  flex: 1;
  border-radius: 2px;
  background: rgba(47, 107, 255, 0.28);
  transition: background 0.3s;
}
.wave.playing span {
  animation: wavePulse 1.1s ease-in-out infinite alternate;
  background: var(--primary);
}
@keyframes wavePulse {
  from { transform: scaleY(0.55); opacity: 0.55; }
  to { transform: scaleY(1); opacity: 1; }
}
.rec-time {
  font-family: monospace;
  font-size: 12px;
  color: var(--text-2);
}
.rec-player.disabled .play-btn {
  opacity: 0.45;
  cursor: not-allowed;
}
.rec-progress {
  position: relative;
  height: 5px;
  background: var(--bg-deep);
  border-radius: 99px;
  margin: 10px 7px 0;
  cursor: pointer;
}
.rec-progress.disabled {
  cursor: not-allowed;
  opacity: 0.45;
}
.rec-progress span {
  display: block;
  height: 100%;
  border-radius: 99px;
  background: var(--primary);
  transition: width 0.08s linear;
}
.rec-thumb {
  position: absolute;
  top: 50%;
  width: 11px;
  height: 11px;
  border: 2px solid #fff;
  border-radius: 50%;
  background: var(--primary);
  box-shadow: 0 1px 5px rgba(47, 107, 255, 0.45);
  transform: translate(-50%, -50%);
  pointer-events: none;
}
.rec-controls {
  display: flex;
  align-items: center;
  gap: 7px;
  margin: 9px 4px 0;
}
.rec-skip {
  border: 1px solid var(--border);
  background: var(--card);
  color: var(--text-2);
  border-radius: 6px;
  padding: 4px 8px;
  font-size: 10.5px;
  line-height: 1;
}
.rec-skip:hover:not(:disabled) {
  border-color: var(--primary);
  color: var(--primary);
}
.rec-skip:disabled {
  opacity: 0.4;
  cursor: not-allowed;
}
.rec-controls .text-xs {
  margin-left: auto;
}
.rec-audio {
  display: none;
}
.ticket-created {
  display: flex;
  align-items: center;
  gap: 10px;
  margin-top: 16px;
  padding: 10px 12px;
  border: 1px solid var(--success-soft);
  border-radius: 8px;
  background: var(--success-soft);
  color: var(--success);
  font-size: 12px;
}
.ticket-created > span {
  display: flex;
  align-items: center;
  gap: 6px;
}
.ticket-created .btn {
  margin-left: auto;
}
.detail-grid {
  display: grid;
  grid-template-columns: repeat(3, 1fr);
  gap: 10px;
  margin-top: 16px;
}
.detail-grid div {
  background: var(--card-2);
  border: 1px solid var(--border);
  border-radius: 8px;
  padding: 9px 11px;
  display: flex;
  flex-direction: column;
  gap: 2px;
}
.detail-grid span {
  font-size: 10.5px;
  color: var(--muted);
}
.detail-grid strong {
  font-size: 12.5px;
  font-weight: 500;
}
.sentiment-positive { color: var(--success); }
.sentiment-negative { color: var(--danger); }
.sentiment-neutral { color: var(--muted); }
.section-label {
  font-size: 11.5px;
  font-weight: 600;
  color: var(--muted);
  margin: 18px 0 8px;
  letter-spacing: 0.4px;
}
.summary-box {
  display: flex;
  gap: 9px;
  background: var(--primary-soft-2);
  border: 1px solid var(--primary-soft);
  border-radius: 9px;
  padding: 11px 13px;
  color: var(--text-2);
  font-size: 12.5px;
  line-height: 1.7;
}
.summary-box svg {
  color: var(--primary);
  flex-shrink: 0;
  margin-top: 2px;
}
.transcript {
  display: flex;
  flex-direction: column;
  gap: 12px;
}
.bubble-row {
  display: flex;
  gap: 8px;
  align-items: flex-start;
}
.bubble-row.user {
  flex-direction: row-reverse;
}
.bubble-avatar {
  width: 26px;
  height: 26px;
  border-radius: 7px;
  background: var(--primary-soft);
  color: var(--primary);
  display: grid;
  place-items: center;
  font-size: 10px;
  font-weight: 600;
  flex-shrink: 0;
}
.bubble-row.user .bubble-avatar {
  background: var(--purple-soft);
  color: var(--purple);
}
.bubble-row.transfer .bubble-avatar {
  background: var(--warning-soft);
  color: var(--warning);
}
.bubble-row.transferTalk .bubble-avatar {
  background: var(--primary-soft);
  color: var(--primary);
}
.bubble {
  max-width: 82%;
  background: var(--card-2);
  border: 1px solid var(--border);
  border-radius: 4px 10px 10px 10px;
  padding: 8px 11px;
}
.bubble-row.user .bubble {
  background: var(--primary-soft);
  border-color: transparent;
  border-radius: 10px 4px 10px 10px;
}
.bubble-row.transfer .bubble {
  background: var(--warning-soft);
  border-color: transparent;
}
.bubble-row.transferTalk .bubble {
  background: var(--primary-soft);
  border-color: transparent;
}
.bubble-text {
  font-size: 12.5px;
  line-height: 1.65;
  color: var(--text-2);
}
.bubble-time {
  font-size: 10px;
  color: var(--subtle);
  margin-top: 3px;
}
.drawer-foot {
  display: flex;
  gap: 8px;
  padding: 14px 22px;
  border-top: 1px solid var(--border);
}
.drawer-foot .btn-primary {
  margin-left: auto;
}
@media (max-width: 1000px) {
  .stat-row { grid-template-columns: 1fr 1fr; }
}
</style>
