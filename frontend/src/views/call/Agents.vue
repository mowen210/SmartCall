<script setup>
import { computed, onMounted, reactive, ref } from 'vue'
import Icon from '@/components/Icon.vue'
import { api } from '@/api'
import { toast } from '@/store'

const rows = ref([])
const models = ref([])
const voices = ref([])
const kbList = ref([])
const loading = ref(false)
const syncing = ref(false)

// 实时语音可用的内置音色；数据库中的“01”等展示编号不是 DashScope 有效音色，不放进下拉。
const builtinVoices = [
  { id: 'builtin-tina', name: 'Tina', display: '通用女声' },
  { id: 'builtin-cherry', name: 'Cherry', display: '通用女声' },
  { id: 'builtin-ethan', name: 'Ethan', display: '通用男声' },
]
const voiceOptions = computed(() => {
  const names = new Set(builtinVoices.map((v) => v.name))
  const custom = voices.value.filter((v) => {
    const name = String(v.name || '').trim()
    return name && !names.has(name) && !/^\d+$/.test(name)
  })
  return [...builtinVoices, ...custom]
})

async function load() {
  loading.value = true
  try {
    const [agentData, modelData, voiceData] = await Promise.all([
      api.callList('agents'),
      api.callList('models'),
      api.callList('voices'),
    ])
    rows.value = Array.isArray(agentData) ? agentData : []
    models.value = Array.isArray(modelData) ? modelData : []
    voices.value = Array.isArray(voiceData) ? voiceData : []
  } catch (error) {
    toast(error.message || '智能体加载失败', 'error')
  } finally {
    loading.value = false
  }
}

onMounted(load)
const drawerOpen = ref(false)
const editing = ref(null)
const tab = ref('base')
const form = reactive({
  name: '', desc: '', model: 'qwen-plus', voice: 'Tina', kb: '', kbId: '', welcome: '', prompt: '', temperature: 0.7, maxTurns: 20,
})

const stats = computed(() => [
  { label: '智能体总数', value: rows.value.length, icon: 'bot', tone: 'blue', note: '当前租户配置' },
  { label: '启用中', value: rows.value.filter((a) => a.status === '启用').length, icon: 'check-circle', tone: 'green', note: '实时承接来电' },
  { label: '实时语音', value: rows.value.filter((a) => a.type === '实时语音').length, icon: 'phone-call', tone: 'purple', note: '语音对话类型' },
  { label: '绑定模型', value: new Set(rows.value.map((a) => a.model).filter(Boolean)).size, icon: 'star', tone: 'orange', note: '已引用模型数' },
])

function openConfig(agent, isNew = false) {
  editing.value = isNew ? null : agent
  tab.value = 'base'
  Object.assign(form, isNew ? {
    name: '', desc: '', model: 'qwen-plus', voice: 'Tina', kb: '', kbId: '', welcome: '', prompt: '', temperature: 0.7, maxTurns: 20,
  } : {
    name: agent.name,
    desc: agent.desc,
    model: agent.model,
    voice: agent.voice,
    kb: agent.kb || '',
    kbId: agent.kbId || '',
    welcome: agent.greeting || '您好，我是' + agent.name + '，很高兴为您服务。',
    prompt: agent.prompt || ('你是 SmartCall 的' + agent.name + '，请使用简洁、礼貌、专业的中文回答客户问题。'),
    temperature: 0.7,
    maxTurns: 20,
  })
  drawerOpen.value = true
}

function normalizeProvider(provider) {
  const raw = String(provider || '').trim()
  if (!raw) return 'dashscope'
  const lower = raw.toLowerCase()
  if (['dashscope', '通义', '百炼', '阿里云', 'qwen', 'bailian'].some((key) => lower.includes(key))) {
    return 'dashscope'
  }
  return raw
}

async function save() {
  if (!form.name) {
    toast('请填写智能体名称', 'error')
    return
  }
  const model = models.value.find((m) => m.name === form.model)
  const payload = {
    name: form.name,
    desc: form.desc || '新建的 AI 智能体',
    provider: normalizeProvider(model?.provider || '通义千问'),
    model: form.model,
    voice: form.voice,
    kb: form.kb,
    kbId: form.kbId,
    greeting: form.welcome,
    prompt: form.prompt,
    status: editing.value ? editing.value.status === '启用' : true,
  }
  try {
    if (editing.value) {
      await api.callUpdate('agents', editing.value.id, payload)
      toast('智能体配置已保存')
    } else {
      await api.callCreate('agents', payload)
      toast('智能体已创建')
    }
    drawerOpen.value = false
    await load()
  } catch (error) {
    toast(error.message || '保存失败', 'error')
  }
}

async function toggle(a) {
  const next = a.status === '启用' ? '停用' : '启用'
  try {
    await api.callUpdate('agents', a.id, { status: next === '启用' })
    toast(`${a.name} 已${next}`)
    await load()
  } catch (error) {
    toast(error.message || '状态更新失败', 'error')
  }
}

function onKbChange() {
  const selected = kbList.value.find((item) => String(item.id) === String(form.kbId))
  form.kb = selected?.name || ''
}

async function syncKnowledge() {
  syncing.value = true
  try {
    const data = await api.maxkbKnowledgeBases()
    kbList.value = Array.isArray(data) ? data : []
    toast(kbList.value.length ? `已同步 ${kbList.value.length} 个 MaxKB 知识库` : 'MaxKB 暂无知识库')
  } catch (error) {
    toast(error.message || '知识库同步失败，请检查 MaxKB 配置', 'error')
  } finally {
    syncing.value = false
  }
}

async function remove(a) {
  if (!confirm(`确认删除智能体 ${a.name}？`)) return
  try {
    await api.callDelete('agents', a.id)
    toast('已删除')
    await load()
  } catch (error) {
    toast(error.message || '删除失败', 'error')
  }
}
</script>

<template>
  <div class="page">
    <div class="page-head">
      <div class="page-title-icon"><Icon name="bot" :size="20" /></div>
      <div>
        <h1>智能体</h1>
        <p>配置 AI 客服机器人的人设、模型、音色与知识库，支持多场景独立编排。</p>
      </div>
      <div class="page-actions">
        <button class="btn" :disabled="syncing" @click="syncKnowledge"><Icon name="refresh" :size="14" />{{ syncing ? '同步中...' : '同步知识库' }}</button>
        <button class="btn btn-primary" @click="openConfig(null, true)"><Icon name="plus" :size="15" />新建智能体</button>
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

    <div class="agent-grid">
      <div v-for="a in rows" :key="a.id" class="card agent-card" :class="{ disabled: a.status === '停用' }">
        <div class="agent-head">
          <span class="agent-icon" :style="{ background: a.color + '18', color: a.color }"><Icon :name="a.icon" :size="21" /></span>
          <div class="agent-title">
            <div class="agent-name">{{ a.name }}</div>
            <div class="agent-sub">{{ a.model }}</div>
          </div>
          <span class="badge" :class="a.status === '启用' ? 'badge-success' : 'badge-neutral'"><span class="dot"></span>{{ a.status }}</span>
        </div>
        <p class="agent-desc">{{ a.desc }}</p>
        <div class="agent-meta">
          <span><Icon name="mic" :size="13" />{{ a.voice }}</span>
          <span><Icon name="book-open" :size="13" />{{ a.kb || '未绑定知识库' }}</span>
        </div>
        <div class="agent-stats">
          <div><strong>{{ a.calls.toLocaleString() }}</strong><span>累计接待</span></div>
          <div><strong>{{ a.satisfaction }}%</strong><span>满意度</span></div>
          <div class="agent-actions">
            <button class="btn btn-sm" @click="openConfig(a)"><Icon name="settings" :size="13" />配置</button>
            <button class="switch" :class="{ on: a.status === '启用' }" @click="toggle(a)"></button>
          </div>
        </div>
        <button class="agent-del" title="删除" @click="remove(a)"><Icon name="trash" :size="13" /></button>
      </div>

      <button class="card new-agent" @click="openConfig(null, true)">
        <span class="new-icon"><Icon name="plus" :size="22" /></span>
        <span class="new-title">新建智能体</span>
        <span class="new-desc">选择模型、音色与知识库，快速创建业务机器人</span>
      </button>
    </div>

    <div v-if="drawerOpen" class="drawer-mask" @click.self="drawerOpen = false">
      <div class="drawer" style="width: 560px">
        <div class="drawer-head">
          <div>
            <h3 style="font-size: 16px">{{ editing ? '配置智能体' : '新建智能体' }}</h3>
            <div class="text-xs muted" style="margin-top: 2px">{{ editing ? editing.name : '填写基础信息并绑定模型与知识库' }}</div>
          </div>
          <button class="icon-btn" style="margin-left: auto" @click="drawerOpen = false"><Icon name="x" :size="18" /></button>
        </div>
        <div class="drawer-tabs">
          <button :class="{ active: tab === 'base' }" @click="tab = 'base'">基础配置</button>
          <button :class="{ active: tab === 'model' }" @click="tab = 'model'">模型与音色</button>
          <button :class="{ active: tab === 'prompt' }" @click="tab = 'prompt'">提示词</button>
        </div>
        <div class="drawer-body">
          <template v-if="tab === 'base'">
            <div class="form-grid">
              <div class="field span-2"><label>智能体名称<span class="req">*</span></label><input v-model="form.name" class="input" placeholder="如：售后专员小安" /></div>
              <div class="field span-2"><label>场景描述</label><textarea v-model="form.desc" class="textarea" placeholder="描述该智能体负责的业务范围"></textarea></div>
              <div class="field span-2"><label>绑定知识库</label><select v-model="form.kbId" class="select" @change="onKbChange"><option value="">不绑定知识库</option><option v-for="kb in kbList" :key="kb.id" :value="String(kb.id)">{{ kb.name }}</option><option v-if="form.kb && !kbList.some((item) => String(item.id) === String(form.kbId))" :value="form.kbId">{{ form.kb }}</option></select><span class="hint">点击右上角“同步知识库”获取 MaxKB 列表；保存后写入智能体配置。</span></div>
              <div class="field span-2"><label>欢迎语</label><input v-model="form.welcome" class="input" /></div>
            </div>
          </template>
          <template v-else-if="tab === 'model'">
            <div class="form-grid">
              <div class="field"><label>大语言模型</label><select v-model="form.model" class="select"><option v-for="m in models.filter((x) => x.type === '文本对话' || x.type === '实时语音')" :key="m.id" :value="m.name">{{ m.provider }} · {{ m.name }}</option></select></div>
              <div class="field"><label>语音音色</label><select v-model="form.voice" class="select"><option v-for="v in voiceOptions" :key="v.id" :value="v.name">{{ v.name }} · {{ v.display }}</option></select><span class="hint">实时语音请使用 Tina / Cherry / Ethan 等内置音色</span></div>
              <div class="field span-2">
                <label>温度值 <span class="muted">（{{ form.temperature }}）</span></label>
                <input v-model.number="form.temperature" type="range" min="0" max="1" step="0.1" class="range" />
                <span class="hint">数值越低回答越稳定，越高越有创造性</span>
              </div>
              <div class="field"><label>最大对话轮数</label><input v-model.number="form.maxTurns" type="number" class="input" /></div>
              <div class="field"><label>实时语音模型</label><select class="select"><option>qwen3.5-omni-flash-realtime</option><option>不使用（级联 ASR+TTS）</option></select></div>
            </div>
          </template>
          <template v-else>
            <div class="field">
              <label>系统提示词</label>
              <textarea v-model="form.prompt" class="textarea" style="min-height: 200px" placeholder="定义机器人的人设、语气、边界与业务规则"></textarea>
              <span class="hint">支持变量占位符，如 $customer_name、$order_no</span>
            </div>
            <div class="hint-box" style="margin-top: 14px">
              <strong>提示词建议：</strong>明确角色、任务边界、禁止事项与转人工条件；避免让模型编造订单、金额等业务数据。
            </div>
          </template>
        </div>
        <div class="drawer-foot">
          <button class="btn" @click="drawerOpen = false">取消</button>
          <button class="btn btn-primary" style="margin-left: auto" @click="save">保存配置</button>
        </div>
      </div>
    </div>
  </div>
</template>

<style scoped>
.page-title-icon { width: 40px; height: 40px; border-radius: 10px; background: var(--primary-soft); color: var(--primary); display: grid; place-items: center; flex-shrink: 0; }
.stat-row { display: grid; grid-template-columns: repeat(4, 1fr); gap: 14px; margin-bottom: 14px; }
.stat-card { display: flex; gap: 12px; padding: 15px 18px; }
.stat-ico { width: 36px; height: 36px; border-radius: 9px; display: grid; place-items: center; flex-shrink: 0; }
.stat-ico.blue { background: var(--primary-soft); color: var(--primary); }
.stat-ico.green { background: var(--success-soft); color: var(--success); }
.stat-ico.purple { background: var(--purple-soft); color: var(--purple); }
.stat-ico.orange { background: var(--warning-soft); color: var(--warning); }
.stat-value { font-size: 21px; font-weight: 650; line-height: 1.2; }
.stat-label { font-size: 12px; color: var(--text-2); margin-top: 1px; }
.stat-note { font-size: 10.5px; color: var(--subtle); margin-top: 2px; }
.agent-grid { display: grid; grid-template-columns: repeat(3, 1fr); gap: 14px; }
.agent-card { padding: 17px; position: relative; transition: all 0.18s ease; }
.agent-card:hover { box-shadow: 0 10px 26px -18px rgba(16, 24, 40, 0.4); border-color: var(--border-strong); }
.agent-card.disabled { opacity: 0.72; }
.agent-head { display: flex; align-items: center; gap: 10px; }
.agent-icon { width: 40px; height: 40px; border-radius: 10px; display: grid; place-items: center; flex-shrink: 0; }
.agent-title { flex: 1; min-width: 0; }
.agent-name { font-size: 14px; font-weight: 600; }
.agent-sub { font-size: 10.5px; color: var(--subtle); margin-top: 2px; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
.agent-desc { font-size: 12px; color: var(--muted); line-height: 1.65; margin-top: 11px; min-height: 40px; display: -webkit-box; -webkit-line-clamp: 2; -webkit-box-orient: vertical; overflow: hidden; }
.agent-meta { display: flex; flex-direction: column; gap: 6px; margin-top: 10px; }
.agent-meta span { display: flex; align-items: center; gap: 6px; font-size: 11.5px; color: var(--text-2); }
.agent-meta svg { color: var(--subtle); }
.agent-stats { display: flex; align-items: center; gap: 22px; margin-top: 14px; padding-top: 13px; border-top: 1px dashed var(--border); }
.agent-stats > div:not(.agent-actions) { display: flex; flex-direction: column; }
.agent-stats strong { font-size: 15px; font-weight: 650; }
.agent-stats span { font-size: 10px; color: var(--subtle); }
.agent-actions { margin-left: auto; display: flex; align-items: center; gap: 6px; }
.agent-del { position: absolute; top: 10px; right: 10px; width: 24px; height: 24px; border: 0; border-radius: 6px; background: transparent; color: var(--subtle); opacity: 0; transition: all 0.15s; display: grid; place-items: center; }
.agent-card:hover .agent-del { opacity: 1; }
.agent-del:hover { background: var(--danger-soft); color: var(--danger); }
.new-agent { display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 6px; min-height: 254px; border: 1px dashed var(--border-strong); background: transparent; box-shadow: none; color: var(--muted); }
.new-agent:hover { border-color: var(--primary); color: var(--primary); background: var(--primary-soft-2); }
.new-icon { width: 44px; height: 44px; border-radius: 50%; background: var(--primary-soft); color: var(--primary); display: grid; place-items: center; margin-bottom: 4px; }
.new-title { font-size: 13.5px; font-weight: 500; }
.new-desc { font-size: 11px; color: var(--subtle); max-width: 200px; text-align: center; line-height: 1.5; }
.drawer-tabs { display: flex; gap: 4px; padding: 0 22px; border-bottom: 1px solid var(--border); }
.drawer-tabs button { border: 0; background: transparent; padding: 10px 12px; font-size: 12.5px; color: var(--muted); border-bottom: 2px solid transparent; margin-bottom: -1px; }
.drawer-tabs button.active { color: var(--primary); border-bottom-color: var(--primary); font-weight: 500; }
.drawer-foot { display: flex; padding: 14px 22px; border-top: 1px solid var(--border); }
.range { accent-color: var(--primary); width: 100%; }
.req { color: var(--danger); margin-left: 3px; }
@media (max-width: 1200px) { .agent-grid { grid-template-columns: 1fr 1fr; } .stat-row { grid-template-columns: 1fr 1fr; } }
@media (max-width: 700px) { .agent-grid { grid-template-columns: 1fr; } }
</style>
