require 'linux_input'
require 'uinput/device'

module Uinput
	class Device
		class Initializer
			def add_relative(relative)
				@file.ioctl(UI_SET_RELBIT, (relative.is_a? Symbol) ? LinuxInput.const_get(relative) : relative)
			end
		end
	end
end

keyboard = File.open('/dev/input/event7')

device = Uinput::Device.new do
	self.add_event(:EV_KEY)
	self.add_button(:BTN_LEFT)

	self.add_event(:EV_REL)
	self.add_relative(:REL_X)
	self.add_relative(:REL_Y)
	self.add_relative(:REL_WHEEL)
	self.add_relative(:REL_HWHEEL)
	self.add_event(:EV_SYN)
end

last_x = 0
last_y = 0

scroll_x = 0
scroll_y = 0

btn_state = 0 # released

loop do
	raw_event = keyboard.read LinuxInput::InputEvent.size
	raw_event_ptr = FFI::MemoryPointer.from_string(raw_event)
	event = LinuxInput::InputEvent.new(raw_event_ptr)

	if event[:type] == LinuxInput::EV_KEY and event[:code] == LinuxInput::BTN_STYLUS2
		btn_state = event[:value]
	end

	if btn_state == 0 then next end

	scroll_x = 0
	scroll_y = 0

	if event[:type] == LinuxInput::EV_ABS
		if event[:code] == LinuxInput::ABS_X
			variation_x = event[:value] - last_x

			if variation_x.magnitude < 500 then next end

			if event[:value] > last_x then scroll_x = 1
			elsif event[:value] < last_x then scroll_x = -1 end

			last_x = event[:value]

			device.send_event(:EV_REL, :REL_HWHEEL, scroll_x)
		elsif event[:code] == LinuxInput::ABS_Y
			variation_y = event[:value] - last_y

			if variation_y.magnitude < 500 then next end

			if event[:value] > last_y then scroll_y = -1
			elsif event[:value] < last_y then scroll_y = 1 end

			last_y = event[:value]

			device.send_event(:EV_REL, :REL_WHEEL, scroll_y)
		end
		device.send_event(:EV_SYN, :SYN_REPORT)
	end
end

device.destroy
