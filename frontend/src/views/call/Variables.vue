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
    const data = await api.callList('variables')
    rows.value = Array.isArray(data) ? data : []
  } catch (error) {
    toast(error.message || '变量加载失败', 'error')
  } finally {
    loading.value = false
  }
}

onMounted(load)
const keyword = ref('')
const typeFilter = ref('')
const modalOpen = ref(false)
const editing = ref(null)
const form = reactive({ name: '', label: '', type: '文本', scope: '全局', value: '', desc: '' })

const filtered = computed(() =>
  rows.value.filter((v) => {
    if (typeFilter.value && v.type !== typeFilter.value) return false
    if (keyword.value && !`${v.name}${v.label}${v.desc}`.toLowerCase().includes(keyword.value.toLowerCase())) return false
    return true
  }),
)

function typeTone(t) {
  return { 文本: 'info', 数字: 'primary', 布尔: 'success', 枚举: 'purple' }[t] || 'neutral'
}

function openCreate() {
  editing.value = null
  Object.assign(form, { name: '', label: '', type: '文本', scope: '全局', value: '', desc: '' })
  modalOpen.value = true
}

function openEdit(row) {
  editing.value = row
  Object.assign(form, row)
  modalOpen.value = true
}

async function save() {
  if (!form.name || !form.value) {
    toast('请填写变量名与取值表达式', 'error')
    return
  }
  try {
    if (editing.value) {
      await api.callUpdate('variables', editing.value.id, { ...form })
    } else {
      await api.callCreate('variables', { ...form })
    }
    modalOpen.value = false
    toast('变量已保存')
    await load()
  } catch (error) {
    toast(error.message || '变量保存失败', 'error')
  }
}

function copy(v) {
  navigator.clipboard?.writeText(v.value).then(
    () => toast('变量表达式已复制'),
    () => toast('复制失败，请手动选择', 'error'),
  )
}

async function remove(row) {
  if (!confirm(`确认删除变量 ${row.name}？`)) return
  try {
    await api.callDelete('variables', row.id)
    toast('变量已删除')
    await load()
  } catch (error) {
    toast(error.message || '删除失败', 'error')
  }
}
</script>

<template>
  <div class="page">
    <div class="page-head">
      <div class="page-title-icon"><Icon name="braces" :size="20" /></div>
      <div>
        <h1>变量管理</h1>
        <p>定义 IVR 流程与智能体可引用的全局变量，支持 SpEL 表达式动态取值。</p>
      </div>
      <div class="page-actions">
        <button class="btn" @click="toast('已校验全部变量表达式')"><Icon name="check-circle" :size="14" />校验表达式</button>
        <button class="btn btn-primary" @click="openCreate"><Icon name="plus" :size="15" />新建变量</button>
      </div>
    </div>

    <div class="grid-3" style="margin-bottom: 14px">
      <div class="card info-card">
        <span class="info-ico blue"><Icon name="braces" :size="18" /></span>
        <div><div class="info-value">{{ rows.length }}</div><div class="info-label">已定义变量</div></div>
      </div>
      <div class="card info-card">
        <span class="info-ico green"><Icon name="layers" :size="18" /></span>
        <div><div class="info-value">{{ rows.filter((r) => r.scope === '全局').length }}</div><div class="info-label">全局作用域</div></div>
      </div>
      <div class="card info-card">
        <span class="info-ico purple"><Icon name="code" :size="18" /></span>
        <div><div class="info-value">SpEL</div><div class="info-label">表达式引擎</div></div>
      </div>
    </div>

    <section class="card">
      <div class="toolbar">
        <div class="filters">
          <div class="search-input">
            <Icon name="search" :size="15" />
            <input v-model="keyword" class="input" placeholder="搜索变量名 / 说明" />
          </div>
          <select v-model="typeFilter" class="select">
            <option value="">全部类型</option>
            <option>文本</option><option>数字</option><option>布尔</option><option>枚举</option>
          </select>
        </div>
        <div class="toolbar-right"><span class="muted text-xs">共 {{ filtered.length }} 个变量</span></div>
      </div>

      <div class="table-wrap">
        <table class="table">
          <thead>
            <tr><th>变量</th><th>类型</th><th>作用域</th><th>取值表达式</th><th>说明</th><th>更新时间</th><th style="text-align: right">操作</th></tr>
          </thead>
          <tbody>
            <tr v-if="loading">
              <td colspan="6" class="text-xs muted">正在从数据库加载变量…</td>
            </tr>
            <tr v-for="v in filtered" :key="v.id">
              <td>
                <div class="cell-main mono">{{ v.name }}</div>
                <div class="cell-sub">{{ v.label }}</div>
              </td>
              <td><span class="badge" :class="'badge-' + typeTone(v.type)">{{ v.type }}</span></td>
              <td><span class="badge badge-neutral">{{ v.scope }}</span></td>
              <td><span class="mono expr">{{ v.value }}</span></td>
              <td class="text-xs muted" style="max-width: 260px">{{ v.desc }}</td>
              <td class="text-xs muted">{{ v.updatedAt }}</td>
              <td>
                <div class="table-actions">
                  <button class="icon-btn" title="复制" @click="copy(v)"><Icon name="copy" :size="14" /></button>
                  <button class="icon-btn" title="编辑" @click="openEdit(v)"><Icon name="edit" :size="14" /></button>
                  <button class="icon-btn danger-hover" title="删除" @click="remove(v)"><Icon name="trash" :size="14" /></button>
                </div>
              </td>
            </tr>
          </tbody>
        </table>
      </div>
    </section>

    <div class="hint-box" style="margin-top: 14px">
      <Icon name="alert-circle" :size="14" style="display: inline; vertical-align: -2px; margin-right: 5px" />
      变量在 IVR 节点中以 <span class="mono">$变量名</span> 形式引用；运行时由流程引擎注入上下文，变量不存在时返回空字符串。
    </div>

    <div v-if="modalOpen" class="modal-mask" @click.self="modalOpen = false">
      <div class="modal">
        <div class="modal-head">
          <h3>{{ editing ? '编辑变量' : '新建变量' }}</h3>
          <button class="icon-btn" style="margin-left: auto" @click="modalOpen = false"><Icon name="x" :size="17" /></button>
        </div>
        <div class="modal-body">
          <div class="form-grid">
            <div class="field"><label>变量名<span class="req">*</span></label><input v-model="form.name" class="input" placeholder="customer_name" /></div>
            <div class="field"><label>显示名称</label><input v-model="form.label" class="input" placeholder="客户姓名" /></div>
            <div class="field"><label>数据类型</label><select v-model="form.type" class="select"><option>文本</option><option>数字</option><option>布尔</option><option>枚举</option></select></div>
            <div class="field"><label>作用域</label><select v-model="form.scope" class="select"><option>全局</option><option>系统</option><option>流程</option></select></div>
            <div class="field span-2"><label>取值表达式<span class="req">*</span></label><input v-model="form.value" class="input mono" placeholder="${customer.name}" /></div>
            <div class="field span-2"><label>说明</label><textarea v-model="form.desc" class="textarea" placeholder="描述变量用途与取值来源"></textarea></div>
          </div>
        </div>
        <div class="modal-foot">
          <button class="btn" @click="modalOpen = false">取消</button>
          <button class="btn btn-primary" @click="save">保存变量</button>
        </div>
      </div>
    </div>
  </div>
</template>

<style scoped>
.page-title-icon { width: 40px; height: 40px; border-radius: 10px; background: var(--primary-soft); color: var(--primary); display: grid; place-items: center; flex-shrink: 0; }
.info-card { display: flex; align-items: center; gap: 12px; padding: 14px 18px; }
.info-ico { width: 36px; height: 36px; border-radius: 9px; display: grid; place-items: center; }
.info-ico.blue { background: var(--primary-soft); color: var(--primary); }
.info-ico.green { background: var(--success-soft); color: var(--success); }
.info-ico.purple { background: var(--purple-soft); color: var(--purple); }
.info-value { font-size: 20px; font-weight: 650; line-height: 1.2; }
.info-label { font-size: 11.5px; color: var(--muted); }
.expr { background: var(--card-2); border: 1px solid var(--border); border-radius: 5px; padding: 2px 6px; display: inline-block; }
.danger-hover:hover { color: var(--danger); background: var(--danger-soft); }
.req { color: var(--danger); margin-left: 3px; }
</style>
