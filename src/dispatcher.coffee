{ EventEmitter } = require 'events'

module.exports = class Dispatcher extends EventEmitter
  constructor: (addresses) ->
    super()

    @addresses = for address in (addresses or [])
      priority = Number address?.priority

      unless typeof address?.address is 'string' and address.address.length > 0 and isFinite(priority) and priority > 0
        throw new Error 'Dispatch addresses must include a non-empty address and a positive priority'

      { address: address.address, priority }

    if @addresses.length is 0
      throw new Error 'At least one dispatch address is required'

    @connectionsTotal = 0
    @connectionsByAddress = {}
  
  _prioritiesSum: ->
    (priority for { priority } in @addresses).reduce (a, b) -> a + b

  dispatch: ->
    availableAddress = null # Address whose priority is least respected.
    prevailingAddress = null # Address with the highest priority.
    maxRatioDiff = 0
    maxPriority = 0

    for address in @addresses
      currentRatio = (@connectionsByAddress[address.address] / @connectionsTotal) or 0
      priorityRatio = address.priority / @_prioritiesSum()
      ratioDiff = priorityRatio - currentRatio

      if ratioDiff > maxRatioDiff
        maxRatioDiff = ratioDiff
        availableAddress = address.address
      if address.priority > maxPriority
        maxPriority = address.priority
        prevailingAddress = address.address

    # If the maxDiff approaches zero, it means that all address priorities are currently respected.
    if maxRatioDiff < 0.000001
      @_increment prevailingAddress
      return prevailingAddress
    else
      @_increment availableAddress
      return availableAddress

  _increment: (address) ->
    @connectionsByAddress[address] or= 0
    @connectionsByAddress[address]++
    @connectionsTotal++

  free: (address) =>
    connections = @connectionsByAddress[address] or 0
    return if connections is 0

    @connectionsTotal--
    if connections is 1
      delete @connectionsByAddress[address]
    else
      @connectionsByAddress[address] = connections - 1

