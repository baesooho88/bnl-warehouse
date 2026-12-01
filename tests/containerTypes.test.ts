import { expect, test } from 'vitest'
import { containerTypes } from '../src/components/InboundCard'

test('구분 칸 중복은 걷고 X를 ×로', () => {
  const c = (type: string | null) => ({ no: 'C', type })
  expect(containerTypes([c('20DC X 14'), c('20DC X 14'), c(null)])).toBe('20DC×14')
  expect(containerTypes([c('40HC X 1'), c('20FR X 1')])).toBe('40HC×1 · 20FR×1')
  expect(containerTypes([])).toBe('')
})

import { shownContainers, statusCounts } from '../src/components/InboundCard'

test('컨테이너가 많으면 4개만 보이고 나머지는 "외 N개", 하나 남으면 그냥 다 보인다', () => {
  const nos = (n: number) => Array.from({ length: n }, (_, i) => `C${i}`)
  expect(shownContainers(nos(14), null)).toEqual({ shown: nos(4), more: 10 })
  expect(shownContainers(nos(5), null)).toEqual({ shown: nos(5), more: 0 })
  expect(shownContainers(nos(14), 'C9')).toEqual({ shown: nos(14), more: 0 }) // 알림으로 연 컨테이너는 가리지 않는다
})

test('상태별 개수: 진행 순서(예정→입고→반입), 0개는 뺀다', () => {
  expect(statusCounts(['반입됨', '입고예정', '입고예정', '반입됨', '반입됨'])).toEqual([['입고예정', 2], ['반입됨', 3]])
})
