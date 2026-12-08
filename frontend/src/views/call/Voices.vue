<script setup>
import { computed, onMounted, reactive, ref } from 'vue'
import Icon from '@/components/Icon.vue'
import { api } from '@/api'
import { API_BASE } from '@/api/http'
import { toast } from '@/store'

const rows = ref([])
const loading = ref(false)

async function load() {
  loading.value = true
  try {
    const data = await api.callList('voices')
    rows.value = Array.isArray(data) ? data : []
  } catch (error) {
    toast(error.message || '音色加载失败', 'error')
  } finally {
    loading.value = false
  }
}

onMounted(load)
const gender = ref('全部')
const keyword = ref('')
const playing = ref(null)
const audio = ref(null)
const modalOpen = ref(false)
const editing = ref(null)
const confirmTarget = ref(null)
const fileInput = ref(null)
const uploading = ref(false)
const voiceFileName = ref('')
const form = reactive({ name: '', display: '', gender: '女', provider: '通义千问', scene: '客服接待', voiceFile: '' })

const filtered = computed(() =>
  rows.value.filter((v) => {
    if (gender.value !== '全部' && v.gender !== gender.value) return false
    if (keyword.value && !`${v.name}${v.display}${v.scene}`.toLowerCase().includes(keyword.value.toLowerCase())) return false
    return true
  }),
)

const bars = (id) => Array.from({ length: 26 }, (_, i) => 22 + ((id * 17 + i * 29) % 68))

function voiceHref(value) {
  const file = String(value || '').trim()
  if (!file) return ''
  if (/^\d+$/.test(file)) return `${API_BASE}/smart-resource/file/download/${file}`
  return file
}

function stopAudio() {
  if (audio.value) {
    audio.value.pause()
    audio.value = null
  }
  playing.value = null
}

function play(v) {
  if (playing.value === v.id) {
    stopAudio()
    return
  }
  if (!v.voiceFile) {
    toast('该音色还没有上传参考音频，请先上传后再试听', 'info')
    return
  }
  stopAudio()
  const player = new Audio(voiceHref(v.voiceFile))
  audio.value = player
  player.onended = () => stopAudio()
  player.onerror = () => {
    stopAudio()
    toast('参考音频无法播放，请检查文件地址或格式', 'error')
  }
  playing.value = v.id
  player.play().catch(() => {
    stopAudio()
    toast('参考音频无法播放，请检查文件地址或格式', 'error')
  })
}

function openModal() {
  stopAudio()
  editing.value = null
  voiceFileName.value = ''
  Object.assign(form, { name: '', display: '', gender: '女', provider: '通义千问', scene: '客服接待', voiceFile: '' })
  modalOpen.value = true
}

function openEdit(v) {
  stopAudio()
  editing.value = v
  voiceFileName.value = ''
  Object.assign(form, {
    name: v.voiceId || v.name || '',
    display: v.display || v.name || '',
    gender: v.gender || '女',
    provider: v.provider || '通义千问',
    scene: v.scene || '客服接待',
    voiceFile: v.voiceFile || '',
  })
  modalOpen.value = true
}

function closeModal() {
  if (uploading.value) return
  modalOpen.value = false
}

async function onVoiceFile(event) {
  const file = event.target.files?.[0]
  event.target.value = ''
  if (!file) return
  if (!/\.(wav|mp3|m4a|ogg)$/i.test(file.name)) {
    toast('参考音频仅支持 wav / mp3 / m4a / ogg', 'error')
    return
  }
  if (file.size > 20 * 1024 * 1024) {
    toast('参考音频不能超过 20MB', 'error')
    return
  }
  uploading.value = true
  try {
    const fileId = await api.uploadFile(file)
    // 保存文件 ID，播放地址由前端按当前 API 前缀解析，避免把不可用的外链域名写进数据库
    form.voiceFile = String(fileId)
    voiceFileName.value = file.name
    toast('参考音频上传成功')
  } catch (error) {
    toast(error.message || '参考音频上传失败', 'error')
  } finally {
    uploading.value = false
  }
}

async function toggle(v) {
  const next = v.status === '启用' ? '停用' : '启用'
  try {
    await api.callUpdate('voices', v.id, { status: next === '启用' })
    toast(`音色 ${v.name} 已${next}`)
    await load()
  } catch (error) {
    toast(error.message || '音色更新失败', 'error')
  }
}

function askDelete(row) {
  confirmTarget.value = row
}

async function doDelete() {
  if (!confirmTarget.value) return
  try {
    await api.callDelete('voices', confirmTarget.value.id)
    toast(`音色「${confirmTarget.value.name}」已删除`)
    confirmTarget.value = null
    await load()
  } catch (error) {
    toast(error.message || '音色删除失败', 'error')
  }
}

async function save() {
  if (!form.name) {
    toast('请填写音色标识', 'error')
    return
  }
  if (!form.voiceFile) {
    toast('请先上传参考音频', 'error')
    return
  }
  const payload = {
    name: form.name,
    display: form.display || form.name,
    desc: `${form.gender || ''}声 · ${form.scene || ''}`.trim(),
    voiceFile: form.voiceFile,
  }
  try {
    if (editing.value) {
      await api.callUpdate('voices', editing.value.id, payload)
      toast('音色配置已更新')
    } else {
      await api.callCreate('voices', payload)
      toast('自定义音色已添加')
    }
    modalOpen.value = false
    editing.value = null
    await load()
  } catch (error) {
    toast(error.message || '音色保存失败', 'error')
  }
}
</script>

<template>
  <div class="page">
    <div class="page-head">
      <div class="page-title-icon"><Icon name="mic" :size="20" /></div>
      <div>
        <h1>音色管理</h1>
        <p>管理 TTS 音色、适用场景与启用状态，可绑定到不同 AI 智能体。</p>
      </div>
      <div class="page-actions">
        <button class="btn" @click="toast('已同步厂商音色列表')"><Icon name="refresh" :size="14" />同步音色</button>
        <button class="btn btn-primary" @click="openModal"><Icon name="plus" :size="15" />接入自定义音色</button>
      </div>
    </div>

    <section class="card">
      <div class="toolbar">
        <div class="segmented">
          <button v-for="g in ['全部', '女', '男']" :key="g" :class="{ active: gender === g }" @click="gender = g">{{ g === '全部' ? '全部音色' : g + '声' }}</button>
        </div>
        <div class="filters" style="margin-left: 8px">
          <div class="search-input">
            <Icon name="search" :size="15" />
            <input v-model="keyword" class="input" placeholder="搜索音色 / 场景" />
          </div>
        </div>
        <div class="toolbar-right"><span class="muted text-xs">共 {{ filtered.length }} 个音色</span></div>
      </div>

      <div class="voice-grid">
        <div v-if="loading" class="card" style="padding: 20px">正在从数据库加载音色…</div>
        <div v-for="v in filtered" :key="v.id" class="voice-card" :class="{ off: v.status === '停用' }">
          <div class="voice-top">
            <span class="voice-avatar" :class="v.gender === '女' ? 'female' : 'male'"><Icon name="mic" :size="18" /></span>
            <div class="voice-name">
              {{ v.name }}
              <span class="badge badge-primary" v-if="v.hot">热门</span>
            </div>
            <span class="badge" :class="v.status === '启用' ? 'badge-success' : 'badge-neutral'">{{ v.status }}</span>
          </div>
          <div class="voice-desc">{{ v.display }} · {{ v.lang }} · {{ v.provider }}</div>
          <div class="voice-file-line">
            <a v-if="v.voiceFile" :href="voiceHref(v.voiceFile)" target="_blank" rel="noopener" class="voice-file-link" @click.stop><Icon name="file" :size="12" />参考音频</a>
            <span v-else class="muted text-xs">未上传参考音频</span>
          </div>
          <div class="wave-row">
            <button class="wave-play" :class="{ playing: playing === v.id }" @click="play(v)">
              <Icon :name="playing === v.id ? 'pause' : 'play'" :size="14" />
            </button>
            <div class="wave" :class="{ playing: playing === v.id }">
              <span v-for="(h, i) in bars(v.id)" :key="i" :style="{ height: h + '%' }"></span>
            </div>
            <span class="wave-dur">0:0{{ 3 + (v.id % 4) }}</span>
          </div>
          <div class="voice-foot">
            <span class="badge badge-neutral">{{ v.scene }}</span>
            <div class="voice-actions">
              <button class="icon-btn" title="编辑音色" @click="openEdit(v)"><Icon name="edit" :size="14" /></button>
              <button class="icon-btn danger-hover" title="删除音色" @click="askDelete(v)"><Icon name="trash" :size="14" /></button>
              <button class="switch" :class="{ on: v.status === '启用' }" @click="toggle(v)"></button>
            </div>
          </div>
        </div>
      </div>
    </section>

    <div class="hint-box voice-hint">
      <Icon name="sparkles" :size="15" />
      <span>音色试听使用浏览器播放器模拟，生产环境由 TTS 服务实时合成。可在「智能体」配置中为每个机器人指定默认音色。</span>
    </div>

    <div v-if="modalOpen" class="modal-mask" @click.self="closeModal">
      <div class="modal">
        <div class="modal-head">
          <h3>{{ editing ? '编辑音色' : '接入自定义音色' }}</h3>
          <button class="icon-btn" style="margin-left: auto" :disabled="uploading" @click="closeModal"><Icon name="x" :size="17" /></button>
        </div>
        <div class="modal-body">
          <div class="form-grid">
            <div class="field"><label>音色标识<span class="req">*</span></label><input v-model="form.name" class="input" placeholder="my-voice-01" /></div>
            <div class="field"><label>展示名称</label><input v-model="form.display" class="input" placeholder="品牌专属女声" /></div>
            <div class="field"><label>性别</label><select v-model="form.gender" class="select"><option>女</option><option>男</option></select></div>
            <div class="field"><label>服务商</label><select v-model="form.provider" class="select"><option>通义千问</option><option>阿里云百炼</option><option>自定义</option></select></div>
            <div class="field"><label>适用场景</label><select v-model="form.scene" class="select"><option>客服接待</option><option>售后安抚</option><option>销售顾问</option><option>通知播报</option><option>回访调研</option></select></div>
            <div class="field span-2">
              <label>参考音频<span class="req">*</span></label>
              <div class="upload-row">
                <input ref="fileInput" type="file" accept=".wav,.mp3,.m4a,.ogg,audio/*" class="file-input-hidden" @change="onVoiceFile" />
                <button type="button" class="btn" :disabled="uploading" @click="fileInput?.click()">{{ uploading ? '上传中…' : '选择音频文件' }}</button>
                <a v-if="form.voiceFile" :href="voiceHref(form.voiceFile)" target="_blank" rel="noopener" class="upload-file-name" :title="voiceHref(form.voiceFile)"><Icon name="file" :size="13" />{{ voiceFileName || '已上传参考音频' }}</a>
                <span v-else class="muted text-xs">支持 wav / mp3 / m4a / ogg，建议 10 秒以上，最大 20MB</span>
              </div>
            </div>
          </div>
          <div class="hint-box" style="margin-top: 14px">上传后文件会保存到系统文件库，音色记录会保留参考音频地址；自定义音色需服务商支持声音复刻能力。</div>
        </div>
        <div class="modal-foot">
          <button class="btn" :disabled="uploading" @click="closeModal">取消</button>
          <button class="btn btn-primary" :disabled="uploading" @click="save">保存音色</button>
        </div>
      </div>
    </div>

    <div v-if="confirmTarget" class="modal-mask" @click.self="confirmTarget = null">
      <div class="modal" style="width: 420px">
        <div class="modal-head">
          <h3>删除音色</h3>
          <button class="icon-btn" style="margin-left: auto" @click="confirmTarget = null"><Icon name="x" :size="17" /></button>
        </div>
        <div class="modal-body">
          <div class="strong" style="font-size: 15px">确认删除音色「{{ confirmTarget.name }}」？</div>
          <p class="muted text-sm" style="margin-top: 6px">删除后该音色将从音色库移除，已引用该音色的智能体需要重新选择。</p>
        </div>
        <div class="modal-foot">
          <button class="btn" @click="confirmTarget = null">取消</button>
          <button class="btn btn-danger" @click="doDelete">确认删除</button>
        </div>
      </div>
    </div>
  </div>
</template>

<style scoped>
.page-title-icon { width: 40px; height: 40px; border-radius: 10px; background: var(--primary-soft); color: var(--primary); display: grid; place-items: center; flex-shrink: 0; }
.voice-grid { display: grid; grid-template-columns: repeat(3, 1fr); gap: 14px; padding: 18px 20px; }
.voice-card { border: 1px solid var(--border); border-radius: 10px; padding: 15px; transition: all 0.18s ease; background: var(--card); }
.voice-card:hover { border-color: rgba(47, 107, 255, 0.4); box-shadow: 0 8px 22px -14px rgba(47, 107, 255, 0.5); transform: translateY(-1px); }
.voice-card.off { opacity: 0.65; }
.voice-top { display: flex; align-items: center; gap: 9px; }
.voice-avatar { width: 34px; height: 34px; border-radius: 9px; display: grid; place-items: center; flex-shrink: 0; }
.voice-avatar.female { background: #fdecf3; color: #db2777; }
.voice-avatar.male { background: var(--primary-soft); color: var(--primary); }
.voice-name { font-size: 13.5px; font-weight: 600; display: flex; align-items: center; gap: 6px; flex: 1; }
.voice-name .badge { height: 18px; font-size: 9.5px; padding: 0 5px; }
.voice-desc { font-size: 11.5px; color: var(--muted); margin-top: 8px; }
.voice-file-line { min-height: 18px; margin-top: 5px; display: flex; align-items: center; }
.voice-file-link { display: inline-flex; align-items: center; gap: 4px; font-size: 10.5px; color: var(--primary); text-decoration: none; }
.voice-file-link:hover { text-decoration: underline; }
.wave-row { display: flex; align-items: center; gap: 8px; margin-top: 13px; background: var(--card-2); border: 1px solid var(--border); border-radius: 8px; padding: 8px 10px; }
.wave-play { width: 26px; height: 26px; border-radius: 50%; border: 0; background: var(--primary); color: #fff; display: grid; place-items: center; flex-shrink: 0; }
.wave-play.playing { animation: glow 1.2s infinite; }
@keyframes glow { 50% { box-shadow: 0 0 0 5px rgba(47, 107, 255, 0.15); } }
.wave { flex: 1; height: 24px; display: flex; align-items: center; gap: 2px; }
.wave span { flex: 1; border-radius: 1px; background: rgba(47, 107, 255, 0.3); }
.wave.playing span { animation: w 0.9s ease-in-out infinite alternate; background: var(--primary); }
@keyframes w { from { transform: scaleY(0.55); } to { transform: scaleY(1); } }
.wave-dur { font-size: 10px; color: var(--subtle); font-family: monospace; }
.voice-foot { display: flex; align-items: center; margin-top: 12px; }
.voice-actions { margin-left: auto; display: flex; align-items: center; gap: 6px; }
.voice-hint { margin-top: 14px; display: flex; gap: 8px; align-items: flex-start; }
.voice-hint svg { color: var(--primary); margin-top: 2px; }
.upload-row { display: flex; align-items: center; gap: 10px; flex-wrap: wrap; min-height: 34px; }
.file-input-hidden { display: none; }
.upload-file-name { display: inline-flex; align-items: center; gap: 4px; max-width: 260px; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; font-size: 11.5px; color: var(--primary); text-decoration: none; }
.upload-file-name:hover { text-decoration: underline; }
.req { color: var(--danger); margin-left: 3px; }
@media (max-width: 1100px) { .voice-grid { grid-template-columns: 1fr 1fr; } }
@media (max-width: 700px) { .voice-grid { grid-template-columns: 1fr; } }
</style>
