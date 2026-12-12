-- 証拠ボード（NUI）の開閉と保存

Board = {}

local open = false

function Board.isOpen()
    return open
end

local function payload(view)
    return {
        title = view.title,
        summary = view.summary,
        secondsLeft = view.secondsLeft,
        cards = view.cards,
        board = view.board,
        questions = view.questions,
    }
end

function Board.open(view)
    if not view then return end
    open = true
    SetNuiFocus(true, true)
    SendNUIMessage({ action = 'open', data = payload(view) })
end

function Board.refresh(view)
    SendNUIMessage({ action = 'refresh', data = payload(view) })
end

function Board.close()
    if not open then return end
    open = false
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
end

local function saveBoard(board)
    if type(board) ~= 'table' then return end
    lib.callback.await('suimag-detective:server:saveBoard', false, board)
    if State.view then State.view.board = board end
end

RegisterNUICallback('close', function(data, cb)
    cb('ok')
    open = false
    SetNuiFocus(false, false)
    saveBoard(data and data.board)
end)

RegisterNUICallback('save', function(data, cb)
    cb('ok')
    saveBoard(data and data.board)
end)

RegisterNUICallback('submit', function(data, cb)
    cb('ok')
    if type(data) ~= 'table' or type(data.answers) ~= 'table' then return end
    -- 確認ダイアログが NUI のフォーカスを奪うので、いったんボードを閉じる
    saveBoard(data.board)
    Board.close()
    local confirm = lib.alertDialog({
        header = '推理を提出する',
        content = '提出すると案件は終わります。よろしいですか？',
        centered = true,
        cancel = true,
    })
    if confirm ~= 'confirm' then
        Board.open(State.view)
        return
    end
    SubmitAnswers(data.answers)
end)
