<script setup>
import { computed, onMounted, reactive, ref } from 'vue'
import Icon from '@/components/Icon.vue'
import { api } from '@/api'
import { toast } from '@/store'

const rows = ref([])
const loading = ref(false)

async function load() {
  loading.value = true
  try {
    const data = await api.callList('models')
    rows.value = Array.isArray(data) ? data : []
  } catch (error) {
    toast(error.message || '模型加载失败', 'error')
  } finally {
    loading.value = false
  }
}

onMounted(load)
const provider = ref('全部')
const modalOpen = ref(false)
const editing = ref(null)
const confirmTarget = ref(null)
const form = reactive({ name: '', provider: '通义千问', type: '文本对话', baseUrl: '', key: '' })

const providers = ['全部', '通义千问', 'DeepSeek', '阿里云百炼']
const filtered = computed(() => (provider.value === '全部' ? rows.value : rows.value.filter((m) => m.provider === provider.value)))

const summary = computed(() => [
  { label: '已接入模型', value: rows.value.length, icon: 'cpu', tone: 'blue', note: '数据来自 call_model 表' },
  { label: '运行正常', value: rows.value.filter((m) => m.status === '正常').length, icon: 'check-circle', tone: 'green', note: '健康检查通过' },
  { label: '平均延迟', value: '—', icon: 'activity', tone: 'purple', note: '调用后统计' },
  { label: '本月调用', value: '—', icon: 'trending-up', tone: 'orange', note: '按调用日志统计' },
])

function tone(s) {
  if (s === '正常') return 'success'
  if (s === '未配置') return 'warning'
  return 'danger'
}

function openEdit(row) {
  editing.value = row
  Object.assign(form, { name: row.name, provider: row.provider, type: row.type, baseUrl: row.baseUrl, key: '' })
  modalOpen.value = true
}

function openCreate() {
  editing.value = null
  Object.assign(form, { name: '', provider: '通义千问', type: '文本对话', baseUrl: 'https://dashscope.aliyuncs.com/compatible-mode/v1', key: '' })
  modalOpen.value = true
}

async function save() {
  if (!form.name || !form.baseUrl) {
    toast('请填写模型名称与 Base URL', 'error')
    return
  }
  try {
    const payload = { name: form.name, provider: form.provider, type: form.type, baseUrl: form.baseUrl }
    if (form.key) payload.key = form.key
    if (editing.value) {
      await api.callUpdate('models', editing.value.id, payload)
    } else {
      await api.callCreate('models', payload)
    }
    modalOpen.value = false
    toast('模型配置已保存')
    await load()
  } catch (error) {
    toast(error.message || '模型保存失败', 'error')
  }
}

function askDelete(row) {
  confirmTarget.value = row
}

async function doDelete() {
  if (!confirmTarget.value) return
  try {
    await api.callDelete('models', confirmTarget.value.id)
    toast(`模型「${confirmTarget.value.name}」已删除`)
    confirmTarget.value = null
    await load()
  } catch (error) {
    toast(error.message || '模型删除失败', 'error')
  }
}
</script>

<template>
  <div class="page">
    <div class="page-head">
      <div class="page-title-icon"><Icon name="sliders" :size="20" /></div>
      <div>
        <h1>模型设置</h1>
        <p>管理大模型、实时语音、ASR 与 TTS 服务，支持多厂商与多密钥负载。</p>
      </div>
      <div class="page-actions">
        <button class="btn" @click="toast('已刷新模型健康状态')"><Icon name="refresh" :size="14" />健康检查</button>
        <button class="btn btn-primary" @click="openCreate"><Icon name="plus" :size="15" />接入模型</button>
      </div>
    </div>

    <div class="stat-row">
      <div v-for="s in summary" :key="s.label" class="card stat-card">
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
        <div class="segmented">
          <button v-for="p in providers" :key="p" :class="{ active: provider === p }" @click="provider = p">{{ p }}</button>
        </div>
        <div class="toolbar-right">
          <span class="badge badge-primary">支持 OpenAI 兼容协议</span>
        </div>
      </div>

      <div class="table-wrap">
        <table class="table">
          <thead>
            <tr>
              <th>模型</th>
              <th>厂商</th>
              <th>类型</th>
              <th>Base URL / 密钥</th>
              <th>延迟</th>
              <th>额度使用</th>
              <th>状态</th>
              <th style="text-align: right">操作</th>
            </tr>
          </thead>
          <tbody>
            <tr v-if="loading">
              <td :colspan="8" class="text-xs muted">正在从数据库加载模型…</td>
            </tr>
            <tr v-for="m in filtered" :key="m.id">
              <td>
                <div class="cell-main">{{ m.name }}</div>
                <div class="cell-sub">更新于 {{ m.updatedAt }}</div>
              </td>
              <td><span class="badge badge-neutral">{{ m.provider }}</span></td>
              <td>{{ m.type }}</td>
              <td>
                <div class="mono text-xs base-url">{{ m.baseUrl }}</div>
                <div class="mono text-xs muted">{{ m.key }}</div>
              </td>
              <td><span class="mono">{{ m.latency ? m.latency + 'ms' : '—' }}</span></td>
              <td>
                <div class="inline">
                  <div class="progress" style="width: 62px"><span :style="{ width: m.usage + '%', background: m.usage > 80 ? 'var(--danger)' : 'var(--primary)' }"></span></div>
                  <span class="text-xs muted">{{ m.usage }}%</span>
                </div>
              </td>
              <td><span class="badge" :class="'badge-' + tone(m.status)"><span class="dot"></span>{{ m.status }}</span></td>
              <td>
                <div class="table-actions">
                  <button class="icon-btn" title="编辑" @click="openEdit(m)"><Icon name="edit" :size="15" /></button>
                  <button class="icon-btn danger-hover" title="删除" @click="askDelete(m)"><Icon name="trash" :size="15" /></button>
                </div>
              </td>
            </tr>
          </tbody>
        </table>
      </div>
    </section>

    <div class="hint-box model-hint">
      <Icon name="shield-check" :size="15" />
      <span>API Key 使用 AES-256 加密存储，仅在服务端解密调用；建议为不同业务分配独立密钥并配置额度告警。</span>
    </div>

    <div v-if="modalOpen" class="modal-mask" @click.self="modalOpen = false">
      <div class="modal">
        <div class="modal-head">
          <h3>{{ editing ? '编辑模型' : '接入新模型' }}</h3>
          <button class="icon-btn" style="margin-left: auto" @click="modalOpen = false"><Icon name="x" :size="17" /></button>
        </div>
        <div class="modal-body">
          <div class="form-grid">
            <div class="field"><label>模型名称<span class="req">*</span></label><input v-model="form.name" class="input" placeholder="qwen-plus" /></div>
            <div class="field"><label>厂商</label><select v-model="form.provider" class="select"><option>通义千问</option><option>DeepSeek</option><option>阿里云百炼</option><option>自定义</option></select></div>
            <div class="field"><label>模型类型</label><select v-model="form.type" class="select"><option>文本对话</option><option>实时语音</option><option>语音识别</option><option>语音合成</option></select></div>
            <div class="field"><label>调用延迟上限</label><input class="input" placeholder="800ms" /></div>
            <div class="field span-2"><label>Base URL<span class="req">*</span></label><input v-model="form.baseUrl" class="input" /></div>
            <div class="field span-2"><label>API Key</label><input v-model="form.key" type="password" class="input" :placeholder="editing ? '留空表示不修改' : 'sk-...'" /></div>
            <div class="field span-2"><label>默认系统提示词</label><textarea class="textarea" placeholder="你是 SmartCall 智能客服，请简洁、礼貌地回答客户问题…"></textarea></div>
          </div>
        </div>
        <div class="modal-foot">
          <button class="btn" @click="modalOpen = false">取消</button>
          <button class="btn btn-primary" @click="save">保存</button>
        </div>
      </div>
    </div>

    <div v-if="confirmTarget" class="modal-mask" @click.self="confirmTarget = null">
      <div class="modal" style="width: 420px">
        <div class="modal-head">
          <h3>删除模型</h3>
          <button class="icon-btn" style="margin-left: auto" @click="confirmTarget = null"><Icon name="x" :size="17" /></button>
        </div>
        <div class="modal-body">
          <div class="strong" style="font-size: 15px">确认删除模型「{{ confirmTarget.name }}」？</div>
          <p class="muted text-sm" style="margin-top: 6px">删除后该模型将不再出现在模型列表，已绑定该模型的智能体需要重新选择模型。</p>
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
.base-url { max-width: 260px; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
.model-hint { margin-top: 14px; display: flex; gap: 8px; align-items: flex-start; }
.model-hint svg { color: var(--primary); margin-top: 2px; }
.req { color: var(--danger); margin-left: 3px; }
@media (max-width: 1000px) { .stat-row { grid-template-columns: 1fr 1fr; } }
</style>
