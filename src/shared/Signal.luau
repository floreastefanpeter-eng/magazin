--!strict
-- Un semnal minimal: un sistem anunta ceva, celelalte asculta.

export type Signal<T...> = {
	connect: (handler: (T...) -> ()) -> (),
	fire: (T...) -> (),
}

local Signal = {}

function Signal.new<T...>(): Signal<T...>
	local handlers: { (T...) -> () } = {}
	return {
		connect = function(handler: (T...) -> ())
			table.insert(handlers, handler)
		end,
		fire = function(...: T...)
			for _, handler in handlers do
				task.spawn(handler, ...)
			end
		end,
	}
end

return Signal
